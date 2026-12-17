import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:snapfast/config.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/platform_guidance.dart';
import 'package:snapfast/platform/health_log_hook.dart';
import 'package:snapfast/platform/health_share.dart';
import 'package:snapfast/platform/health_share_store.dart';
import 'package:snapfast/platform/health_sync.dart';
import 'package:snapfast/platform/health_sync_service.dart';
import 'package:snapfast/state/providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('client ids stay stable and fasting is not written', () {
    const at = 1_700_000_000_000;
    final first = HealthOutgoing.build(
      meals: [
        const HealthRecord(kind: 'meal', atMs: at, name: 'Soup', kcal: 180, protein: 8, carbs: 12, fat: 6),
        const HealthRecord(kind: 'meal', atMs: at, name: 'Soup', kcal: 90),
      ],
      water: const [HealthRecord(kind: 'water', atMs: at, ml: 250)],
      weights: const [HealthRecord(kind: 'weight', atMs: at, kg: 70.5)],
      fasts: const [HealthRecord(kind: 'fast', atMs: at)],
    );
    final second = HealthOutgoing.build(
      meals: const [HealthRecord(kind: 'meal', atMs: at, name: 'Soup', kcal: 90), HealthRecord(kind: 'meal', atMs: at, name: 'Soup', kcal: 180, protein: 8, carbs: 12, fat: 6)],
      water: const [HealthRecord(kind: 'water', atMs: at, ml: 0)],
      weights: const [HealthRecord(kind: 'weight', atMs: at, kg: 0)],
      fasts: const [HealthRecord(kind: 'fast', atMs: at, name: '16:8')],
    );
    expect(first.map((row) => row.kind).toSet(), {'meal', 'water', 'weight'});
    expect(first.where((row) => row.kind == 'meal').map((row) => row.clientId).toList(), ['sf:m:$at', 'sf:m:$at:2']);
    expect(first.singleWhere((row) => row.kind == 'water').clientId, 'sf:w:$at');
    expect(first.singleWhere((row) => row.kind == 'weight').clientId, 'sf:kg:$at');
    expect(second.map((row) => row.clientId), ['sf:m:$at', 'sf:m:$at:2']);
    expect(first.any((row) => row.kind.contains('target')), isFalse);
  });

  test('a matching remote row is not written again after a reinstall', () {
    const at = 50;
    final local = HealthOutgoing.build(
      meals: const [HealthRecord(kind: 'meal', atMs: at, name: 'Oats', kcal: 300, protein: 10, carbs: 40, fat: 8)],
      water: const [HealthRecord(kind: 'water', atMs: at, ml: 200)],
      weights: const [HealthRecord(kind: 'weight', atMs: at, kg: 68)],
    );
    final remote = [
      for (final row in local) HealthRecord(kind: row.kind, atMs: row.atMs, name: row.name, kcal: row.kcal, protein: row.protein, carbs: row.carbs, fat: row.fat, ml: row.ml, kg: row.kg, clientId: '', uuid: 'hk-${row.kind}'),
    ];
    final batch = HealthWritePlan.decide(outgoing: local, remote: remote, ledger: const {}, remoteReadOk: true);
    expect(batch.write, isEmpty);
    expect(batch.replace, isEmpty);
    expect(batch.skipped, local.length);
  });

  test('an edited meal replaces the old row once', () {
    const at = 80;
    final local = HealthOutgoing.build(
      meals: const [HealthRecord(kind: 'meal', atMs: at, name: 'Oats', kcal: 320, protein: 11, carbs: 42, fat: 8)],
      water: const [],
      weights: const [],
    );
    final remote = [
      HealthRecord(kind: 'meal', atMs: at, name: 'Oats', kcal: 300, protein: 10, carbs: 40, fat: 8, clientId: local.single.clientId, uuid: 'old-meal'),
    ];
    final batch = HealthWritePlan.decide(outgoing: local, remote: remote, ledger: const {}, remoteReadOk: true);
    expect(batch.write, isEmpty);
    expect(batch.replace, hasLength(1));
    expect(batch.replace.single.deleteUuid, 'old-meal');
    expect(batch.replace.single.record.kcal, 320);
  });

  test('a failed remote read trusts the ledger and does not write a copy', () {
    const at = 90;
    final local = HealthOutgoing.build(
      meals: const [HealthRecord(kind: 'meal', atMs: at, name: 'Tea', kcal: 2)],
      water: const [],
      weights: const [],
    );
    final ledger = {local.single.clientId: HealthFingerprint.of(local.single)};
    final batch = HealthWritePlan.decide(outgoing: local, remote: const [], ledger: ledger, remoteReadOk: false);
    expect(batch.write, isEmpty);
    expect(batch.skipped, 1);
  });

  test('retries a retryable write and stops on a hard failure', () async {
    var calls = 0;
    final ok = await HealthRetry.run(() async {
      calls++;
      if (calls < 3) throw const HealthWriteException(retryable: true);
      return true;
    }, wait: (_) async {});
    expect(ok, isTrue);
    expect(calls, 3);

    var hard = 0;
    final stopped = await HealthRetry.run(() async {
      hard++;
      throw const HealthWriteException(retryable: false);
    }, wait: (_) async {});
    expect(stopped, isFalse);
    expect(hard, 1);
  });

  test('only another app\'s weight is imported', () {
    final rows = HealthOutgoing.importWeights(
      remote: const [
        HealthRecord(kind: 'meal', atMs: 1, name: 'Elsewhere', kcal: 10, origin: 'other.app'),
        HealthRecord(kind: 'water', atMs: 2, ml: 100, origin: 'other.app'),
        HealthRecord(kind: 'weight', atMs: 3, kg: 70, origin: 'other.app'),
        HealthRecord(kind: 'weight', atMs: 4, kg: 71, origin: 'snapfast'),
        HealthRecord(kind: 'weight', atMs: 5, kg: 72, origin: 'com.snapfast.app'),
      ],
      weightTimes: const {},
      ownPackage: 'com.snapfast.app',
    );
    expect(rows, hasLength(1));
    expect(rows.single.kg, 70);
  });

  test('copy stays humble and gentle lines hide digits', () {
    final banned = RegExp(r'\b(fail|failed|streak|should|must|missed|broke|lost)\b', caseSensitive: false);
    for (final line in HealthShareCopy.lines) {
      expect(line, isNot(contains(banned)), reason: line);
    }
    for (final line in HealthShareCopy.gentleLines) {
      expect(RegExp(r'\d').hasMatch(line), isFalse, reason: line);
    }
    expect(HealthShareCopy.notAdvice, contains('not medical advice'));
    expect(HealthShareCopy.fastBody, contains('no fasting record'));
    expect(HealthShareCopy.settingsIntro, contains('reads weight only'));
    final now = DateTime(2026, 6, 15, 15);
    final phrases = [
      HealthShareCopy.relativeSync(now.millisecondsSinceEpoch, now, gentle: false),
      HealthShareCopy.relativeSync(now.subtract(const Duration(minutes: 5)).millisecondsSinceEpoch, now, gentle: false),
      HealthShareCopy.relativeSync(now.subtract(const Duration(hours: 3)).millisecondsSinceEpoch, now, gentle: false),
      HealthShareCopy.relativeSync(now.subtract(const Duration(hours: 30)).millisecondsSinceEpoch, now, gentle: false),
    ];
    expect(phrases, ['Just now', '5 minutes ago', '3 hours ago', 'Yesterday']);
    for (final phrase in phrases) {
      expect(phrase, isNot(contains(banned)), reason: phrase);
    }
    final quiet = HealthShareCopy.relativeSync(now.subtract(const Duration(hours: 3)).millisecondsSinceEpoch, now, gentle: true);
    expect(quiet, 'Synced');
    expect(RegExp(r'\d').hasMatch(quiet), isFalse);
  });

  test('platform files declare the narrow permission set', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.health.WRITE_NUTRITION'));
    expect(manifest, contains('android.permission.health.WRITE_HYDRATION'));
    expect(manifest, contains('android.permission.health.READ_WEIGHT'));
    expect(manifest, contains('android.permission.health.WRITE_WEIGHT'));
    expect(manifest, isNot(contains('READ_NUTRITION')));
    expect(manifest, isNot(contains('READ_HYDRATION')));
    expect(manifest, isNot(contains('READ_STEPS')));
    expect(manifest, isNot(contains('EXERCISE')));
    expect(manifest, isNot(contains('SLEEP')));
    expect(manifest, isNot(contains('MINDFULNESS')));
    expect(manifest, contains('HealthConnectRationaleActivity'));
    expect(manifest, contains('androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE'));
    expect(manifest, contains('android.intent.action.VIEW_PERMISSION_USAGE'));
    expect(manifest, contains('android:targetActivity=".HealthConnectRationaleActivity"'));
    final activity = File('android/app/src/main/kotlin/com/snapfast/app/MainActivity.kt').readAsStringSync();
    expect(activity, contains('FlutterFragmentActivity'));
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('reads weight'));
    expect(plist, contains('Fasting sessions stay on this iPhone'));
    expect(plist, isNot(contains('reads weight, water, and meals')));
    final entitlements = File('ios/Runner/Runner.entitlements').readAsStringSync();
    expect(entitlements, contains('com.apple.developer.healthkit'));
    expect(entitlements, isNot(contains('healthkit.access')));
    final onboarding = File('lib/features/onboarding_screen.dart').readAsStringSync();
    expect(onboarding, isNot(contains('health-share')));
    expect(onboarding, isNot(contains('HealthSharePage')));
    expect(onboarding, isNot(contains('connectHealth')));
    expect(AppRelease.name, '2.37.1');
    expect(AppRelease.code, 79);
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: 2.37.1+79'));
  });

  test('connect stays off when permission is denied or Health Connect is missing', () async {
    final denied = _ScriptedHealth(grant: false);
    final deniedBox = _box(denied);
    addTearDown(deniedBox.dispose);
    final deniedReport = await deniedBox.read(healthSyncServiceProvider).connect(HealthShareChoice.standard);
    expect(deniedReport.connected, isFalse);
    expect(deniedReport.note, PlatformGuidance.healthDenied);
    expect(deniedBox.read(settingsProvider).healthSync, isFalse);

    final missing = _ScriptedHealth(ready: false, note: PlatformGuidance.healthMissing);
    final missingBox = _box(missing);
    addTearDown(missingBox.dispose);
    final missingReport = await missingBox.read(healthSyncServiceProvider).connect(HealthShareChoice.standard);
    expect(missingReport.connected, isFalse);
    expect(missingReport.note, PlatformGuidance.healthMissing);
    expect(missing.pushed, isEmpty);
  });

  test('a partial grant connects only the kinds that were allowed', () async {
    final gateway = _ScriptedHealth(missing: {'water'});
    final box = _box(gateway);
    addTearDown(box.dispose);
    final report = await box.read(healthSyncServiceProvider).connect(HealthShareChoice.standard);
    expect(report.connected, isTrue);
    expect(report.note, HealthShareCopy.partial);
    expect(box.read(settingsProvider).healthSync, isTrue);
    expect(gateway.asked, contains('meal'));
    expect(gateway.asked, isNot(contains('fast')));
  });

  test('sync writes once, retries, and does not duplicate after a reinstall', () async {
    final db = SnapFastDb.memory();
    const at = 1_700_000_100_000;
    await db.insertMeal(MealRowsCompanion.insert(timestamp: at, name: 'Oats', calories: 300, proteinG: 10, carbsG: 40, fatG: 8));
    await db.insertWater(at, 250);
    await db.insertWeight(at, 68);
    await db.insertFast(FastRowsCompanion.insert(startMs: at, targetHours: 16, protocolId: '16-8'));

    final gateway = _ScriptedHealth(failuresLeft: 2);
    final box = _box(gateway, db: db, settings: const Settings(healthSync: true));
    addTearDown(box.dispose);
    final first = await box.read(healthSyncServiceProvider).sync();
    expect(first.connected, isTrue);
    expect(gateway.pushed.map((row) => row.kind).toSet(), {'meal', 'water', 'weight'});
    expect(gateway.pushed.any((row) => row.kind == 'fast'), isFalse);
    expect(gateway.attempts, greaterThanOrEqualTo(3));
    final ids = gateway.pushed.map((row) => row.clientId).toList();
    expect(ids.toSet(), ids.toSet());
    expect(ids, containsAll(['sf:m:$at', 'sf:w:$at', 'sf:kg:$at']));

    final again = _ScriptedHealth(remote: [...gateway.remote]);
    final reinstall = _box(again, db: db, settings: const Settings(healthSync: true));
    addTearDown(reinstall.dispose);
    await reinstall.read(healthSyncServiceProvider).sync();
    expect(again.pushed, isEmpty);
  });

  test('an edit deletes the old row and writes the new one', () async {
    final db = SnapFastDb.memory();
    const at = 1_700_000_200_000;
    final id = await db.insertMeal(MealRowsCompanion.insert(timestamp: at, name: 'Oats', calories: 300, proteinG: 10, carbsG: 40, fatG: 8));
    final gateway = _ScriptedHealth(remote: [
      const HealthRecord(kind: 'meal', atMs: at, name: 'Oats', kcal: 300, protein: 10, carbs: 40, fat: 8, clientId: 'sf:m:$at', uuid: 'old-meal'),
    ]);
    final box = _box(gateway, db: db, settings: const Settings(healthSync: true));
    addTearDown(box.dispose);
    final meal = (await db.allMeals()).singleWhere((row) => row.id == id);
    await db.replaceMeal(meal.copyWith(calories: 340));
    await box.read(healthSyncServiceProvider).sync();
    expect(gateway.deleted.map((row) => row.uuid), contains('old-meal'));
    expect(gateway.pushed, hasLength(1));
    expect(gateway.pushed.single.kcal, 340);
    expect(gateway.pushed.single.version, greaterThan(1));
  });

  test('revoked permission writes nothing and turns sharing off', () async {
    final db = SnapFastDb.memory();
    await db.insertMeal(MealRowsCompanion.insert(timestamp: 10, name: 'Tea', calories: 2, proteinG: 0, carbsG: 0, fatG: 0));
    final gateway = _ScriptedHealth(missing: {'meal', 'water', 'weightWrite', 'weightRead'});
    final box = _box(gateway, db: db, settings: const Settings(healthSync: true));
    addTearDown(box.dispose);
    final report = await box.read(healthSyncServiceProvider).sync();
    expect(report.note, HealthShareCopy.revoked);
    expect(report.connected, isFalse);
    expect(box.read(settingsProvider).healthSync, isFalse);
    expect(gateway.pushed, isEmpty);
  });

  test('disconnect leaves shared rows and delete removes only this app\'s ledger', () async {
    final gateway = _ScriptedHealth(deleteSharedResult: 3);
    final store = MemoryHealthShareStore();
    await store.remember('sf:m:1', 'meal|Tea|2.00|0.00|0.00|0.00|0.00|0.00|0.00');
    final box = _box(gateway, store: store, settings: const Settings(healthSync: true));
    addTearDown(box.dispose);
    final off = await box.read(healthSyncServiceProvider).disconnect();
    expect(off.note, PlatformGuidance.healthDisconnected);
    expect(box.read(settingsProvider).healthSync, isFalse);
    expect(gateway.deleteSharedCalls, 0);
    expect(await store.ledger(), isNotEmpty);

    final removed = await box.read(healthSyncServiceProvider).deleteShared();
    expect(removed.note, HealthShareCopy.deleted);
    expect(gateway.deleteSharedCalls, 1);
    expect(await store.ledger(), isEmpty);
  });

  test('a removed log asks the platform to delete that one row', () async {
    final gateway = _ScriptedHealth();
    final box = _box(gateway, settings: const Settings(healthSync: true));
    addTearDown(box.dispose);
    await box.read(healthSyncServiceProvider).onLocalChange(const HealthLogEvent(kind: 'fast', atMs: 9, removed: true));
    expect(gateway.deleted, isEmpty);
    await box.read(healthSyncServiceProvider).onLocalChange(const HealthLogEvent(kind: 'water', atMs: 9, removed: true));
    expect(gateway.deleted.single.clientId, 'sf:w:9');
  });

  test('weight read from health is not written back', () async {
    final db = SnapFastDb.memory();
    final gateway = _ScriptedHealth(pullRows: const [
      HealthRecord(kind: 'weight', atMs: 77, kg: 64, origin: 'scale.app'),
    ]);
    final box = _box(gateway, db: db, settings: const Settings(healthSync: true));
    addTearDown(box.dispose);
    await box.read(healthSyncServiceProvider).sync();
    final weights = await db.allWeights();
    expect(weights, hasLength(1));
    expect(weights.single.source, 'health');
    expect(gateway.pushed.where((row) => row.kind == 'weight'), isEmpty);
    await box.read(healthSyncServiceProvider).sync();
    expect(gateway.pushed.where((row) => row.kind == 'weight'), isEmpty);
    expect(await db.allWeights(), hasLength(1));
  });
}

ProviderContainer _box(
  _ScriptedHealth gateway, {
  SnapFastDb? db,
  HealthShareStore? store,
  Settings settings = const Settings(),
}) {
  return ProviderContainer(overrides: [
    settingsSeedProvider.overrideWithValue(settings),
    settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
    dbProvider.overrideWithValue(db ?? SnapFastDb.memory()),
    healthGatewayProvider.overrideWithValue(gateway),
    healthShareStoreProvider.overrideWithValue(store ?? MemoryHealthShareStore()),
  ]);
}

class _ScriptedHealth extends HealthGateway {
  _ScriptedHealth({
    this.ready = true,
    this.grant = true,
    this.note = PlatformGuidance.healthReady,
    this.missing = const {},
    this.failuresLeft = 0,
    this.deleteSharedResult = 0,
    List<HealthRecord> remote = const [],
    this.pullRows = const [],
  }) : remote = [...remote];

  bool ready;
  bool grant;
  String note;
  Set<String> missing;
  int failuresLeft;
  int deleteSharedResult;
  final List<HealthRecord> remote;
  final List<HealthRecord> pullRows;
  final List<HealthRecord> pushed = [];
  final List<({String kind, String clientId, String uuid, int atMs})> deleted = [];
  Set<String> asked = const {};
  int attempts = 0;
  int deleteSharedCalls = 0;

  @override
  Future<HealthAvailability> availability() async {
    return HealthAvailability(ready: ready, installed: ready, note: note);
  }

  @override
  Future<bool> connect() => connectKinds({'meal', 'water', 'weightWrite', 'weightRead'});

  @override
  Future<bool> connectKinds(Set<String> kinds) async {
    asked = kinds;
    if (!grant) return false;
    return missing.length < kinds.length;
  }

  @override
  Future<HealthAccess> accessFor(Set<String> kinds) async => HealthAccess(missing: missing.intersection(kinds));

  @override
  Future<void> disconnect() async {}

  @override
  Future<int> push(List<HealthRecord> rows) async {
    attempts++;
    if (failuresLeft > 0) {
      failuresLeft--;
      throw const HealthWriteException(retryable: true);
    }
    pushed.addAll(rows);
    remote.addAll(rows);
    return rows.length;
  }

  @override
  Future<List<HealthRecord>> pull() async => pullRows;

  @override
  Future<List<HealthRecord>> ownWrites() async => remote;

  @override
  Future<int> deleteShared() async {
    deleteSharedCalls++;
    return deleteSharedResult;
  }

  @override
  Future<bool> deleteClient({required String kind, required String clientId, String uuid = '', int atMs = 0}) async {
    deleted.add((kind: kind, clientId: clientId, uuid: uuid, atMs: atMs));
    remote.removeWhere((row) => row.uuid == uuid || (clientId.isNotEmpty && row.clientId == clientId));
    return true;
  }
}
