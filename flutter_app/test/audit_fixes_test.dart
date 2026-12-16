import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:snapfast/boot.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/body_entry.dart';
import 'package:snapfast/domain/release_audit.dart';
import 'package:snapfast/domain/route_gate.dart';
import 'package:snapfast/widgets/log_gate.dart';
import 'package:snapfast/widgets/snap_guard.dart';

void main() {
  test('the first frame does not wait on the database or Firebase', () {
    expect(AppBoot.firebaseReady, isFalse);
    expect(AppBoot.accountReady(configured: true, firebaseReady: false), isFalse);
    expect(AppBoot.accountReady(configured: false, firebaseReady: false), isTrue);
    expect(AppBoot.backgroundSteps, containsAll(['database', 'firebase', 'app-check']));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.contains('await SnapFastDb.open()'), isFalse);
    expect(main.contains('LogGate'), isTrue);
    expect(main.contains('AppBoot.deferred'), isTrue);
    final boot = File('lib/boot.dart').readAsStringSync();
    expect(boot.contains('Firebase.initializeApp'), isTrue);
    expect(boot.contains('FirebaseAppCheck.instance.activate'), isTrue);
    expect(boot.contains("debugNote('app-check'"), isTrue);
  });

  testWidgets('the shell waits in a humble note until the database opens', (tester) async {
    final gate = Completer<SnapFastDb>();
    var framed = false;
    await tester.pumpWidget(LogGate(
      opening: gate.future,
      onFrame: () => framed = true,
      ready: (_) => const Directionality(textDirection: TextDirection.ltr, child: Text('ready')),
    ));
    expect(find.text(LogGate.waiting), findsOneWidget);
    expect(find.text('ready'), findsNothing);
    await tester.pump();
    expect(framed, isTrue);
    gate.complete(SnapFastDb.memory());
    await tester.pump();
    await tester.pump();
    expect(find.text('ready'), findsOneWidget);
    expect(find.text(LogGate.waiting), findsNothing);
  });

  testWidgets('a database that will not open stays on a humble note', (tester) async {
    final gate = Completer<SnapFastDb>();
    await tester.pumpWidget(LogGate(
      opening: gate.future,
      ready: (_) => const Text('ready'),
    ));
    gate.completeError(StateError('disk'));
    await tester.pump();
    await tester.pump();
    expect(find.text(LogGate.failed), findsOneWidget);
    expect(find.text('ready'), findsNothing);
    expect(find.textContaining('StateError'), findsNothing);
    expect(find.textContaining('disk'), findsNothing);
  });

  test('unknown links are not sent to Today', () {
    expect(RouteGate.redirect(onboarded: true, location: '/no-such-page'), isNull);
    expect(RouteGate.redirect(onboarded: true, location: '/today'), isNull);
    expect(RouteGate.redirect(onboarded: true, location: '/me/privacy'), isNull);
    expect(RouteGate.redirect(onboarded: true, location: '/onboarding'), '/today');
    expect(RouteGate.redirect(onboarded: false, location: '/no-such-page'), '/onboarding');
    expect(RouteGate.known('/me/privacy'), isTrue);
    expect(RouteGate.known('/no-such-page'), isFalse);
    final router = File('lib/router.dart').readAsStringSync();
    expect(router.contains("return '/today'"), isFalse);
    expect(router.contains('RouteGate.redirect'), isTrue);
    expect(router.contains('RouteLog.missing'), isTrue);
  });

  testWidgets('an unknown deep link shows the missing page and logs the path', (tester) async {
    RouteLog.resetForTest();
    final router = GoRouter(
      initialLocation: '/invite/secret?token=hidden',
      errorBuilder: (context, state) {
        RouteLog.missing(state.uri.path);
        return const SnapErrorFallback(note: RouteGate.missing);
      },
      redirect: (context, state) => RouteGate.redirect(onboarded: true, location: state.uri.path),
      routes: [
        GoRoute(path: '/today', builder: (context, state) => const Text('Today')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text(RouteGate.missing), findsOneWidget);
    expect(find.text('Today'), findsNothing);
    expect(find.textContaining('secret'), findsNothing);
    expect(find.textContaining('hidden'), findsNothing);
    expect(RouteLog.seen, ['/invite/secret']);
  });

  test('a prod release without a keystore fails and staging can still use the debug key', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(ReleaseAudit.releaseBuildIssues(gradle), isEmpty);
    expect(gradle.contains('throw GradleException("A prod release needs SNAPFAST_KEYSTORE. Refusing to sign it with the debug key.")'), isTrue);
    expect(gradle.contains('name.contains("Prod") && name.contains("Release")'), isTrue);
    expect(gradle.contains('signingConfigs.getByName("debug")'), isTrue);
  });

  test('android backup is off and excludes the database and meal photos', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(ReleaseAudit.manifestIssues(manifest), isEmpty);
    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml').readAsStringSync();
    final legacy = File('android/app/src/main/res/xml/backup_rules.xml').readAsStringSync();
    for (final xml in [rules, legacy]) {
      expect(xml, contains('snapfast.db'));
      expect(xml, contains('app_flutter'));
      expect(xml, contains('domain="file"'));
      expect(xml, contains('domain="database"'));
    }
    expect(rules, contains('<cloud-backup>'));
    expect(rules, contains('<device-transfer>'));
    expect(manifest, contains('android:allowBackup="false"'));
  });

  test('skipping onboarding stores no placeholder body', () {
    final skipped = BodyEntry.read(skipped: true, weight: '70', height: '170', age: '30');
    expect(skipped.known, isFalse);
    expect(skipped.weightKg, isNull);
    final stored = const Settings().copyWith(clearBody: true, onboarded: true);
    expect(stored.weightKg, isNull);
    expect(stored.heightCm, isNull);
    expect(stored.age, isNull);
    expect(stored.hasBody, isFalse);
    expect(stored.profile, isNull);
    expect(stored.toJson().containsKey('wKg'), isFalse);
    expect(stored.toJson().containsKey('hCm'), isFalse);
    expect(stored.toJson().containsKey('age'), isFalse);
    final roundTrip = Settings.fromJson(stored.toJson());
    expect(roundTrip.weightKg, isNull);
    expect(roundTrip.age, isNull);
    final legacy = Settings.fromJson({'wKg': 82, 'hCm': 175, 'age': 41});
    expect(legacy.weightKg, 82);
    expect(legacy.heightCm, 175);
    expect(legacy.age, 41);
    expect(legacy.profile?.age, 41);
    final absent = Settings.fromJson({'onboarded': true});
    expect(absent.weightKg, isNull);
    expect(absent.heightCm, isNull);
    expect(absent.age, isNull);
    final typed = BodyEntry.read(skipped: false, weight: '64', height: '168', age: '29');
    expect(typed.known, isTrue);
    expect(typed.weightKg, 64);
  });

  test('privacy docs match 2.34.0 and the backup promise', () {
    final privacy = File('../docs/privacy.md').readAsStringSync();
    final policy = File('../docs/privacy-policy.md').readAsStringSync();
    final older = File('../docs/PRIVACY_POLICY.md').readAsStringSync();
    final inApp = File('lib/domain/surface_copy.dart').readAsStringSync();
    expect(privacy, contains('2.34.0'));
    expect(privacy.contains('2.11 app'), isFalse);
    expect(privacy, contains('snapfast.db'));
    expect(privacy, contains('meal photos'));
    expect(policy, contains('2.34.0'));
    expect(policy.contains('v1.3.0'), isFalse);
    expect(policy, contains('Android automatic backup is off'));
    expect(older, contains('2.34.0'));
    expect(older, contains('local database and meal photos'));
    expect(inApp, contains('automatic backup does not copy the log or meal photos'));
  });
}
