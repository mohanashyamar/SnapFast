import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snapfast/boot.dart';
import 'package:snapfast/data/account.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/local_wipe.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/entitlement.dart';

void main() {
  test('a debug App Check provider never runs in a production release', () {
    expect(AppBoot.useDebugProvider(requested: true, debugMode: false, staging: false), isFalse);
    expect(AppBoot.useDebugProvider(requested: true, debugMode: true, staging: false), isTrue);
    expect(AppBoot.useDebugProvider(requested: true, debugMode: false, staging: true), isTrue);
    expect(AppBoot.useDebugProvider(requested: false, debugMode: true, staging: true), isFalse);
  });

  test('email sign-in does not create an account', () {
    final source = File('lib/data/account.dart').readAsStringSync();
    final signIn = source.split('Future<UserCredential> signInEmail').last.split('Future<UserCredential> createAccount').first;
    expect(signIn.contains('createUserWithEmailAndPassword'), isFalse);
    expect(source.contains('sendEmailVerification'), isTrue);
  });

  test('a recent sign-in is required before account deletion', () {
    final now = DateTime.utc(2026, 12, 17, 12);
    expect(AccountService.recentSignIn(last: now.subtract(const Duration(minutes: 4)), now: now), isTrue);
    expect(AccountService.recentSignIn(last: now.subtract(const Duration(minutes: 6)), now: now), isFalse);
    expect(AccountService.recentSignIn(last: null, now: now), isFalse);
  });

  test('Pro stays off until the server is configured and the receipt is current', () {
    const now = 1_700_000_000_000;
    final missing = EntitlementGate.decide(configured: false, active: true, expiresAtMs: now + 1000, nowMs: now, lifetime: false);
    expect(missing.active, isFalse);
    final expired = EntitlementGate.decide(configured: true, active: true, expiresAtMs: now, nowMs: now, lifetime: false);
    expect(expired.reason, 'expired');
    final live = EntitlementGate.decide(configured: true, active: true, expiresAtMs: now + 1000, nowMs: now, lifetime: false);
    expect(live.active, isTrue);
    expect(live.expiresAtMs, now + 1000);
    final cleared = EntitlementGate.applyLaunch(
      const Settings(premium: true, premiumSource: 'store'),
      const EntitlementDecision(active: false, configured: false),
      now,
    );
    expect(cleared.premium, isFalse);
    expect(cleared.premiumSource, isEmpty);
  });

  test('a different account cannot take the on-phone log until it is confirmed', () {
    expect(AccountHandoff.blocks(ownerUid: 'alice', locked: false, nextUid: 'bob', confirmed: false), isTrue);
    expect(AccountHandoff.blocks(ownerUid: 'alice', locked: true, nextUid: 'alice', confirmed: false), isFalse);
    expect(AccountHandoff.blocks(ownerUid: '', locked: true, nextUid: 'bob', confirmed: false), isTrue);
    expect(AccountHandoff.blocks(ownerUid: 'alice', locked: false, nextUid: 'bob', confirmed: true), isFalse);
    expect(AccountHandoff.blocks(ownerUid: '', locked: false, nextUid: 'alice', confirmed: false), isFalse);
  });

  test('an existing iOS database moves into Application Support and is not copied twice', () async {
    final root = await Directory.systemTemp.createTemp('snapfast-db');
    final documents = Directory('${root.path}/documents')..createSync();
    final support = Directory('${root.path}/support')..createSync();
    final legacy = File('${documents.path}/snapfast.db')..writeAsStringSync('snapfast');
    final next = DbFile.databaseFile(ios: true, documents: documents, support: support);
    await DbFile.migrate(legacy, next);
    expect(next.readAsStringSync(), 'snapfast');
    expect(legacy.existsSync(), isFalse);
    legacy.writeAsStringSync('newer');
    await DbFile.migrate(legacy, next);
    expect(next.readAsStringSync(), 'snapfast');
    expect(DbFile.databaseFile(ios: false, documents: documents, support: support).path, legacy.path);
    await root.delete(recursive: true);
  });

  test('account deletion removes meal photos and companion files', () async {
    final root = await Directory.systemTemp.createTemp('snapfast-wipe');
    final meals = Directory('${root.path}/meal-photos')..createSync();
    File('${meals.path}/a.jpg').writeAsStringSync('photo');
    final support = Directory('${root.path}/support')..createSync();
    File('${support.path}/coach-history.json').writeAsStringSync('[]');
    File('${support.path}/companion-alice.json').writeAsStringSync('[]');
    await LocalWipe.files(mealDir: meals, supportDir: support, ownerUid: 'alice');
    expect(meals.existsSync(), isFalse);
    expect(File('${support.path}/coach-history.json').existsSync(), isFalse);
    expect(File('${support.path}/companion-alice.json').existsSync(), isFalse);
    await root.delete(recursive: true);
  });
}
