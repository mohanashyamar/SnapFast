import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/widget_board.dart';
import 'package:snapfast/features/home_controls_page.dart';
import 'package:snapfast/features/widget_confirm_page.dart';
import 'package:snapfast/platform/reminders.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final now = DateTime(2026, 12, 4, 15);
  final religious = RegExp(r'\b(ramadan|suhoor|iftar|prayer|mosque|crescent|allah|quran|bible|church)\b');
  final medical = RegExp(r'ketosis|autophagy|fat burn|doctor|diagnos|detox|guilt|should|must');

  WidgetFace face({
    required bool gentle,
    required bool missed,
    required bool locked,
    DateTime? at,
    FastingInput input = const FastingInput(),
  }) {
    final clock = at ?? now;
    final status = FastingEngine.status(input, clock);
    final elapsed = FastingEngine.elapsedHours(status, clock);
    final stage = FastingEngine.stageAt(status.inEatingWindow || status.fastingOff ? 0 : elapsed);
    return WidgetBoard.compose(
      now: clock,
      status: status,
      stage: stage,
      gentle: gentle,
      missed: missed,
      locked: locked,
    );
  }

  test('gentle shows the stage word and hides every digit', () {
    final start = now.subtract(const Duration(hours: 20));
    final deep = face(
      gentle: true,
      missed: false,
      locked: false,
      input: FastingInput(activeFastStartMs: start.millisecondsSinceEpoch),
    );
    expect(deep.state, 'Deep in your fast');
    expect(deep.stage, isEmpty);
    expect(deep.showClock, isFalse);
    expect(deep.clock, isEmpty);
    expect(RegExp(r'\d').hasMatch(deep.spoken), isFalse);
    expect(deep.action, 'end');

    final early = face(
      gentle: true,
      missed: false,
      locked: false,
      input: FastingInput(activeFastStartMs: now.subtract(const Duration(hours: 5)).millisecondsSinceEpoch),
    );
    expect(early.state, 'Settling in');
    expect(RegExp(r'\d').hasMatch(early.spoken), isFalse);
  });

  test('faith copy stays free of religious imagery and medical claims', () {
    final fasting = face(gentle: false, missed: false, locked: false, input: FastingInput(activeFastStartMs: now.subtract(const Duration(hours: 13)).millisecondsSinceEpoch));
    expect(fasting.state, 'Fasting');
    expect(fasting.stage, 'Steady');
    expect(fasting.showClock, isTrue);
    expect(fasting.clock, contains(':'));
    final blob = '${fasting.state} ${fasting.stage} ${fasting.spoken} ${WidgetBoard.widgetBody}'.toLowerCase();
    expect(religious.hasMatch(blob), isFalse);
    expect(medical.hasMatch(blob), isFalse);

    final eating = face(gentle: false, missed: false, locked: false, at: DateTime(2026, 12, 4, 13));
    expect(eating.state, 'Eating window');
    expect(eating.countDown, isTrue);
    expect(eating.action, 'start');
    expect(eating.actionLabel, 'Start fast');
  });

  test('missed and locked stay slate and never red', () {
    expect(WidgetBoard.slate, 0xFF6B7785);
    expect(WidgetBoard.slate, isNot(WidgetBoard.neverRed));
    final missed = face(
      gentle: false,
      missed: true,
      locked: false,
      input: FastingInput(activeFastStartMs: now.subtract(const Duration(hours: 2)).millisecondsSinceEpoch),
    );
    expect(missed.tone, WidgetTone.missed);
    expect(missed.state, 'Fasting');
    final locked = face(gentle: false, missed: true, locked: true);
    expect(locked.tone, WidgetTone.locked);
    expect(locked.action, 'open');
    expect(locked.showClock, isFalse);
    expect(locked.state, 'Paused');
    expect(ratio(WidgetBoard.slate, WidgetBoard.canvasDark), greaterThanOrEqualTo(3));
    expect(ratio(WidgetBoard.slate, WidgetBoard.canvasLight), greaterThanOrEqualTo(3));
    expect(ratio(WidgetBoard.helpOnDark, WidgetBoard.canvasDark), greaterThanOrEqualTo(4.5));
    expect(ratio(WidgetBoard.helpOnLight, WidgetBoard.canvasLight), greaterThanOrEqualTo(4.5));
    expect(ratio(0xFFF2F5F7, 0xFF12161C), greaterThanOrEqualTo(4.5));
    expect(ratio(0xFF12161C, 0xFFF3F5F7), greaterThanOrEqualTo(4.5));
  });

  test('the chronometer base counts up from a start and down toward an end', () {
    expect(WidgetBoard.chronometerBase(nowElapsed: 1000, nowWall: 5000, anchorWall: 2000, countDown: false), 1000 - (5000 - 2000));
    expect(WidgetBoard.chronometerBase(nowElapsed: 1000, nowWall: 5000, anchorWall: 9000, countDown: true), 1000 + (9000 - 5000));
    final running = face(
      gentle: false,
      missed: false,
      locked: false,
      input: FastingInput(activeFastStartMs: now.subtract(const Duration(hours: 2, minutes: 5)).millisecondsSinceEpoch),
    );
    expect(running.countDown, isFalse);
    expect(running.clock, '2:05');
    expect(running.refreshAtMs, greaterThan(now.millisecondsSinceEpoch));
  });

  test('each reminder can be chosen, and quiet hours still hold', () {
    final base = DateTime(2026, 12, 4, 11);
    final all = ReminderPlanner.plan(
      now: base,
      remindersOn: true,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      activeFastStartMs: base.subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
      targetHours: 16,
      hydration: true,
      ramadan: false,
      fastStart: true,
      fastEnd: true,
      weekly: true,
    );
    expect(all.map((item) => item.id), containsAll([
      ReminderPlanner.windowOpen,
      ReminderPlanner.windowClose,
      ReminderPlanner.fastTarget,
      ReminderPlanner.weeklyNote,
    ]));
    expect(all.where((item) => item.id >= ReminderPlanner.hydrationBase), isNotEmpty);
    final weekly = all.singleWhere((item) => item.id == ReminderPlanner.weeklyNote);
    expect(weekly.body, WidgetBoard.weeklyNotice);
    expect(RegExp(r'\d').hasMatch(weekly.body), isFalse);
    expect(medical.hasMatch(weekly.body.toLowerCase()), isFalse);

    final startOnly = ReminderPlanner.plan(
      now: base,
      remindersOn: true,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      activeFastStartMs: 0,
      targetHours: 16,
      hydration: false,
      ramadan: false,
      fastStart: true,
      fastEnd: false,
      weekly: false,
    );
    expect(startOnly.map((item) => item.id), [ReminderPlanner.windowClose]);

    final hushed = ReminderPlanner.plan(
      now: base,
      remindersOn: true,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      activeFastStartMs: 0,
      targetHours: 0,
      hydration: false,
      ramadan: false,
      quietHours: true,
      quietStartMinute: 16 * 60,
      quietEndMinute: 18 * 60,
      weekly: true,
    );
    final moved = hushed.singleWhere((item) => item.id == ReminderPlanner.weeklyNote);
    expect(ReminderPlanner.inQuiet(moved.when, 16 * 60, 18 * 60), isFalse);
    expect(moved.when.hour, 18);
  });

  test('autumn fall-back schedules the next calendar morning, not 23:30 the same night', () {
    tzdata.initializeTimeZones();
    final ny = tz.getLocation('America/New_York');
    // 1 Nov 2026 is the US fall-back. Noon is after the clocks have gone back.
    final now = tz.TZDateTime(ny, 2026, 11, 1, 12);
    final plan = ReminderPlanner.plan(
      now: now,
      remindersOn: true,
      eatingStartMinute: 30,
      fastHours: 16,
      activeFastStartMs: 0,
      targetHours: 16,
      hydration: false,
      ramadan: true,
      suhoorAt: tz.TZDateTime(ny, 2026, 11, 1, 0, 30),
      iftarAt: tz.TZDateTime(ny, 2026, 11, 1, 17, 30),
      fastStart: false,
      fastEnd: true,
    );
    final open = plan.singleWhere((item) => item.id == ReminderPlanner.windowOpen);
    final suhoor = plan.singleWhere((item) => item.id == ReminderPlanner.suhoor);
    final iftar = plan.singleWhere((item) => item.id == ReminderPlanner.iftar);
    // 00:30 plus 24 hours is 23:30 on 1 Nov. The next 00:30 is the morning of 2 Nov,
    // still in New York, after the clocks have gone back (UTC-5).
    for (final when in [open.when, suhoor.when]) {
      expect(when, isA<tz.TZDateTime>());
      expect((when as tz.TZDateTime).location, ny);
      expect(when.year, 2026);
      expect(when.month, 11);
      expect(when.day, 2);
      expect(when.hour, 0);
      expect(when.minute, 30);
      expect(when.timeZoneOffset, const Duration(hours: -5));
    }
    expect(iftar.when.day, 1);
    expect(iftar.when.hour, 17);
    expect(iftar.when.minute, 30);
  });

  test('reminder choices survive a settings round trip and stay compatible', () {
    final saved = const Settings(remindFastStart: false, remindFastEnd: true, remindWeekly: true, hydrationReminders: true).toJson();
    final again = Settings.fromJson(saved);
    expect(again.remindFastStart, isFalse);
    expect(again.remindFastEnd, isTrue);
    expect(again.remindWeekly, isTrue);
    final fresh = Settings.fromJson(const {});
    expect(fresh.remindFastStart, isTrue);
    expect(fresh.remindFastEnd, isTrue);
    expect(fresh.remindWeekly, isFalse);
  });

  testWidgets('the home controls section is readable and the targets are 48dp', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await tester.pumpWidget(_scope(db, const Settings(onboarded: true, quietHoursOn: true), const HomeControlsPage()));
    await tester.pump();
    expect(find.text('Home & reminders'), findsOneWidget);
    expect(find.text('Fast start'), findsOneWidget);
    expect(find.text('Fast end'), findsOneWidget);
    expect(find.text('Water'), findsOneWidget);
    expect(find.text('Weekly reflection'), findsOneWidget);
    expect(find.text('Quiet hours'), findsOneWidget);
    expect(find.text(WidgetBoard.widgetBody), findsOneWidget);
    expect(find.byType(Switch), findsNWidgets(5));
    for (final key in const [
      Key('notice-fast-start'),
      Key('notice-fast-end'),
      Key('notice-water'),
      Key('notice-weekly'),
      Key('notice-quiet'),
      Key('quiet-start-minus'),
      Key('quiet-end-plus'),
    ]) {
      expect(tester.getSize(find.byKey(key)).height, greaterThanOrEqualTo(48), reason: '$key');
      expect(tester.getSize(find.byKey(key)).width, greaterThanOrEqualTo(48), reason: '$key');
    }
    expect(find.textContaining('ketosis'), findsNothing);
    expect(find.textContaining('should'), findsNothing);

    await tester.tap(find.text('Weekly reflection'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('the widget confirm waits for a tap before starting', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final store = MemorySettingsStore();
    final router = GoRouter(
      initialLocation: '/confirm',
      routes: [
        GoRoute(path: '/confirm', builder: (context, state) => const WidgetConfirmPage(action: 'start')),
        GoRoute(path: '/today', builder: (context, state) => const SizedBox(key: Key('today-landed'))),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(const Settings(onboarded: true)),
        settingsStoreProvider.overrideWithValue(store),
        dbProvider.overrideWithValue(db),
      ],
      child: SnapCanvas(
        dark: true,
        child: FTheme(
          data: SnapThemes.dark,
          child: MaterialApp.router(theme: ThemeData.dark(), routerConfig: router),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('Start a fast?'), findsOneWidget);
    expect(find.text('Start fast'), findsOneWidget);
    expect(store.saved?.activeFastStartMs ?? 0, 0);
    expect(tester.getSize(find.byKey(const Key('widget-confirm'))).height, greaterThanOrEqualTo(48));

    await tester.tap(find.byKey(const Key('widget-confirm')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(store.saved?.activeFastStartMs ?? 0, greaterThan(0));
    expect(find.byKey(const Key('today-landed')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  });
}

double ratio(int a, int b) {
  final left = Color(a).computeLuminance();
  final right = Color(b).computeLuminance();
  final hi = left > right ? left : right;
  final lo = left > right ? right : left;
  return (hi + 0.05) / (lo + 0.05);
}

Widget _scope(SnapFastDb db, Settings settings, Widget child, {SettingsStore? store}) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(store ?? MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
    ],
    child: SnapCanvas(
      dark: true,
      child: FTheme(
        data: SnapThemes.dark,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(360, 800), disableAnimations: true),
            child: child,
          ),
        ),
      ),
    ),
  );
}
