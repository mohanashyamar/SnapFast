import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/surface_copy.dart';
import 'package:snapfast/platform/billing.dart';
import 'package:snapfast/platform/google_client.dart';
import 'package:snapfast/platform/health_sync.dart';
import 'package:snapfast/platform/notification_gateway.dart';
import 'package:snapfast/platform/reminders.dart';
import 'package:snapfast/platform/wallpaper.dart';
import 'package:snapfast/platform/wear.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/widgets/chrome.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('reminders, wear actions, billing, health, wallpaper, and google client id', () {
    final now = DateTime(2026, 12, 2, 8);
    final quiet = ReminderPlanner.plan(
      now: now,
      remindersOn: false,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      activeFastStartMs: 0,
      targetHours: 16,
      hydration: true,
      ramadan: true,
    );
    expect(quiet, isEmpty);

    final plan = ReminderPlanner.plan(
      now: now,
      remindersOn: true,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      activeFastStartMs: now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
      targetHours: 16,
      hydration: true,
      ramadan: true,
      suhoorAt: DateTime(2026, 12, 2, 5, 7),
      iftarAt: DateTime(2026, 12, 2, 17, 39),
    );
    expect(plan.map((item) => item.id), containsAll([
      ReminderPlanner.windowOpen,
      ReminderPlanner.windowClose,
      ReminderPlanner.fastTarget,
      ReminderPlanner.suhoor,
      ReminderPlanner.iftar,
    ]));
    expect(plan.where((item) => item.id >= ReminderPlanner.hydrationBase), isEmpty);
    expect(plan.every((item) => RegExp(r'[^\x00-\x7F]').hasMatch(item.body)), isFalse);
    expect(plan.any((item) => item.body.toLowerCase().contains('guilt')), isFalse);

    final hushed = ReminderPlanner.plan(
      now: now,
      remindersOn: true,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      activeFastStartMs: now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
      targetHours: 16,
      hydration: true,
      ramadan: true,
      suhoorAt: DateTime(2026, 12, 2, 5, 7),
      iftarAt: DateTime(2026, 12, 2, 17, 39),
      quietHours: true,
      quietStartMinute: 22 * 60,
      quietEndMinute: 7 * 60,
    );
    expect(hushed.map((item) => item.id), contains(ReminderPlanner.iftar));
    expect(hushed.map((item) => item.id), contains(ReminderPlanner.suhoor));
    expect(hushed.map((item) => item.id), isNot(contains(ReminderPlanner.fastTarget)));
    expect(ReminderPlanner.inQuiet(DateTime(2026, 12, 2, 23), 22 * 60, 7 * 60), isTrue);
    expect(ReminderPlanner.inQuiet(DateTime(2026, 12, 2, 12), 22 * 60, 7 * 60), isFalse);

    expect(WearActions.parse('water'), WearAction.water);
    expect(WearActions.parse('start'), WearAction.start);
    expect(WearActions.parse('nope') == null, isTrue);
    const payload = WearPayload(
      activeStart: 5,
      targetH: 16,
      fastH: 16,
      eatStartMin: 720,
      protocol: '16:8',
      inWindow: false,
      at: 9,
      streak: 2,
      kcal: 400,
      kcalTarget: 1800,
      waterMl: 250,
      waterTarget: 2500,
    );
    expect(payload.toMap()['protocol'], '16:8');
    expect(payload.toMap().containsKey('activeStart'), isTrue);
    expect(WearPayload.path, '/snapfast/fast');

    final plans = BillingLogic.choose(const [
      StoreOffer(basePlanId: 'monthly', price: 'US\$4.99', offerToken: 'm'),
      StoreOffer(basePlanId: 'monthly', offerId: 'trial-7d', price: 'US\$4.99', offerToken: 'mt'),
      StoreOffer(basePlanId: 'yearly', price: 'US\$29.99', offerToken: 'y'),
    ]);
    expect(plans.singleWhere((plan) => plan.basePlanId == 'monthly').hasTrial, isTrue);
    expect(plans.singleWhere((plan) => plan.basePlanId == 'monthly').offerToken, 'mt');
    expect(BillingLogic.productId, 'snapfast_premium');
    expect(BillingLogic.stagingPreviewAllowed(debugMode: false, packageName: 'com.snapfast.app'), isFalse);
    expect(BillingLogic.stagingPreviewAllowed(debugMode: false, packageName: 'com.snapfast.app.staging'), isTrue);
    expect(BillingLogic.stagingPreviewAllowed(debugMode: true, packageName: 'com.snapfast.app'), isTrue);
    expect(BillingLogic.grantsPremium('pending'), isFalse);
    expect(BillingLogic.grantsPremium('purchased'), isTrue);

    final incoming = HealthSyncPlan.incoming(
      remote: const [
        HealthRecord(kind: 'weight', atMs: 3, kg: 70, origin: 'other.app'),
        HealthRecord(kind: 'weight', atMs: 4, kg: 71, origin: 'com.snapfast.app'),
      ],
      mealTimes: const {},
      waterTimes: const {},
      weightTimes: const {4},
      ownPackage: 'com.snapfast.app',
    );
    expect(incoming.single.atMs, 3);

    final accent = WallpaperAccent.adapt(SnapPalette.sage, const Color(0xFF9FD3BE), dark: true);
    expect(accent.fasting, const Color(0xFF9FD3BE));
    expect(WallpaperAccent.available(30), isFalse);
    expect(WallpaperAccent.available(31), isTrue);
    expect(GoogleClientId.resolve(dartDefine: '', resource: 'from-json'), 'from-json');
    expect(GoogleClientId.resolve(dartDefine: 'from-define', resource: 'from-json'), 'from-define');
    expect(GoogleClientId.resolve(dartDefine: '  ', resource: ''), isEmpty);
  });

  testWidgets('settings controls reach notifications, health, wear, billing, and google', (tester) async {
    final store = MemorySettingsStore();
    final db = SnapFastDb.memory();
    final notes = MemoryNotificationGateway();
    final health = MemoryHealthGateway();
    final wear = MemoryWearGateway();
    final billing = MemoryBillingGateway();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true)),
        settingsStoreProvider.overrideWithValue(store),
        dbProvider.overrideWithValue(db),
        notificationGatewayProvider.overrideWithValue(notes),
        healthGatewayProvider.overrideWithValue(health),
        wearGatewayProvider.overrideWithValue(wear),
        billingGatewayProvider.overrideWithValue(billing),
      ],
      child: const SnapFastApp(),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('Appearance'));
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.byKey(const Key('material-you')));
    await tester.tap(find.byKey(const Key('material-you')));
    await tester.pumpAndSettle();
    expect(store.saved?.materialYou, isTrue);
    expect(find.text(WallpaperAccent.unavailableNote), findsOneWidget);
    await tester.tap(find.byIcon(FLucideIcons.chevronLeft));
    await tester.pumpAndSettle();

    await _reveal(tester, find.text('Reminders'));
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send test notification'));
    await tester.pumpAndSettle();
    expect(notes.shown?.id, ReminderPlanner.testId);
    expect(find.text('Test notification sent.'), findsOneWidget);
    await tester.tap(find.byIcon(FLucideIcons.chevronLeft));
    await tester.pumpAndSettle();

    await _reveal(tester, find.text('Health & Wear OS'));
    await tester.tap(find.text('Health & Wear OS'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('health-review')), findsNothing);
    expect(find.byKey(const Key('health-disconnect')), findsNothing);
    expect(find.byKey(const Key('health-sync')), findsNothing);
    expect(find.byKey(const Key('health-delete')), findsNothing);
    expect(find.byKey(const Key('wear-sync')), findsNothing);
    expect(find.text('No watch is paired.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('health-connect')));
    await tester.pumpAndSettle();
    expect(find.text('Health sharing'), findsOneWidget);
    await _reveal(tester, find.byKey(const Key('health-share-confirm')));
    await tester.tap(find.byKey(const Key('health-share-confirm')));
    await tester.pumpAndSettle();
    expect(store.saved?.healthSync, isTrue);
    await _reveal(tester, find.byKey(const Key('health-sync')));
    await tester.tap(find.byKey(const Key('health-sync')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing new to sync yet. Meals, water, and weight will move once they are logged.'), findsOneWidget);
    expect(store.saved?.healthLastSyncMs, greaterThan(0));
    expect(find.byKey(const Key('health-connect')), findsNothing);
    expect(find.text('Manage'), findsOneWidget);
    expect(find.byKey(const Key('wear-sync')), findsNothing);
    expect(find.text('No watch is paired.'), findsOneWidget);
    await tester.tap(find.byIcon(FLucideIcons.chevronLeft));
    await tester.pumpAndSettle();

    await _reveal(tester, find.text('Account & Backup'));
    await tester.tap(find.text('Account & Backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('google-sign-in')));
    await tester.pumpAndSettle();
    expect(find.textContaining('web OAuth client'), findsOneWidget);
    await tester.tap(find.byIcon(FLucideIcons.chevronLeft));
    await tester.pumpAndSettle();

    await _reveal(tester, find.text('SnapFast Pro'));
    await tester.tap(find.text('SnapFast Pro'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.byKey(const Key('pro-yearly')));
    expect(find.text(SurfaceCopy.proPricesPending), findsOneWidget);
    expect(find.text(SurfaceCopy.proYearlyDetail), findsOneWidget);
    expect(find.text('Best value'), findsNothing);
    expect(tester.widget<SnapButton>(find.byKey(const Key('pro-yearly'))).onPress == null, isTrue);
    await _reveal(tester, find.byKey(const Key('pro-restore')));
    await tester.tap(find.byKey(const Key('pro-restore')));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('No SnapFast Pro purchase was found.'));
    expect(find.text('No SnapFast Pro purchase was found.'), findsOneWidget);
    expect(kDebugMode, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
  });
}

Future<void> _reveal(WidgetTester tester, Finder target) async {
  for (final delta in const [0.0, -280.0, -280.0, -280.0, -280.0, 1120.0, -280.0, -280.0, -280.0, -280.0, -280.0, -280.0]) {
    if (target.hitTestable().evaluate().isNotEmpty) return;
    if (delta == 0) continue;
    final scrollables = find.byWidgetPredicate((widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down);
    final visible = scrollables.hitTestable();
    final handle = visible.evaluate().isNotEmpty ? visible : scrollables;
    if (handle.evaluate().isEmpty) break;
    await tester.drag(handle.last, Offset(0, delta));
    await tester.pumpAndSettle();
  }
  expect(target.hitTestable(), findsOneWidget);
}
