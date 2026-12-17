import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/rhythm.dart';
import 'package:snapfast/features/journal_screen.dart';
import 'package:snapfast/features/progress_screen.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/day_glyph.dart';
import 'package:snapfast/widgets/snap_curve.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a one-meal week is bars and empty slots, not a zero line', () {
    final plan = curvePlan([0, 0, 400, 0, 0, 0, 0]);
    expect(plan.bars, isTrue);
    expect(plan.heights, hasLength(7));
    expect(plan.heights[2], closeTo(0.8, 0.001));
    expect(plan.heights.where((height) => height == null), hasLength(6));
    expect(plan.heights.contains(0), isFalse);
    expect(curveSpoken([0, 0, 400, 0, 0, 0, 0], quiet: false), 'Logged on 1 of 7 days. 6 days have no log.');
    expect(curveSpoken([420, 420, 0, 420, 420, 0, 0], quiet: false, open: 2), 'Logged on 4 of 5 days. 1 day has no log.');
    expect(curveSpoken([0, 0, 400, 0, 0, 0, 0], quiet: true).contains(RegExp(r'\d')), isFalse);
    final linked = curvePlan([120, 0, 80, 0, 200, 40, 0]);
    expect(linked.bars, isFalse);
    expect(linked.heights.where((height) => height == null), hasLength(3));
    expect(linked.heights.whereType<double>().every((height) => height < 0.9), isTrue);
    expect(curveRuns(curvePlan([420, 420, 0, 420, 420, 0, 0]).heights), [
      [0, 1],
      [3, 4],
    ]);
  });

  test('future days are upcoming and rest is only a marked rest day', () {
    final friday = DateTime(2026, 12, 4);
    final sunday = DateTime(2026, 12, 6);
    final wednesday = DateTime(2026, 12, 2);
    expect(
      FastingEngine.markDay(day: sunday, meals: const [], settings: const FastingInput(), hideCalorieMiss: false, now: friday),
      DayMark.upcoming,
    );
    expect(DayGlyph.label(DayMark.upcoming), 'upcoming');
    expect(
      FastingEngine.markDay(day: wednesday, meals: const [], settings: const FastingInput(), hideCalorieMiss: false, now: friday),
      DayMark.empty,
    );
    expect(DayGlyph.label(DayMark.empty), 'no log');
    expect(
      FastingEngine.markDay(
        day: wednesday,
        meals: const [],
        settings: const FastingInput(),
        hideCalorieMiss: false,
        restDays: {wednesday},
        now: friday,
      ),
      DayMark.pause,
    );
    final week = RhythmRules.week(
      marks: const [DayMark.miss, DayMark.good, DayMark.empty, DayMark.good, DayMark.good, DayMark.upcoming, DayMark.upcoming],
      days: FastingEngine.calendarWeek(friday),
      gentle: false,
      faith: false,
    );
    expect(week.well, '3 days kept a rhythm.');
    final one = RhythmRules.week(
      marks: const [DayMark.empty, DayMark.empty, DayMark.empty, DayMark.empty, DayMark.good, DayMark.upcoming, DayMark.upcoming],
      days: FastingEngine.calendarWeek(friday),
      gentle: false,
      faith: false,
    );
    expect(one.well, '1 day kept a rhythm.');
  });

  test('rest and missed stay slate and read as different days', () {
    expect(DayGlyph.slate, const Color(0xFF6B7785));
    expect(DayGlyph.slate, SnapTokens.pause);
    expect(DayGlyph.slate, isNot(SnapTokens.error));
    expect(DayGlyph.label(DayMark.pause), 'rest');
    expect(DayGlyph.label(DayMark.miss), 'missed');
    expect(DayGlyph.label(DayMark.good), 'fasted');
    expect(DayGlyph.label(DayMark.miss, today: true, letter: 'F'), 'F, missed, today');
    expect(DayGlyph.label(DayMark.miss).contains('X'), isFalse);
  });

  test('one meal reads as a singular', () {
    expect(journalDayLine(kcal: 420, ml: 0, meals: 1), '420 kcal  ·  0 ml  ·  1 meal');
    expect(journalDayLine(kcal: 420, ml: 0, meals: 2), contains('2 meals'));
    expect(journalDayLine(kcal: 420, ml: 0, meals: 1), isNot(contains('1 meals')));
  });

  testWidgets('the welcome ring sits above the title at 360 and 412', (tester) async {
    for (final size in const [Size(360, 800), Size(412, 915)]) {
      await _surface(tester, size);
      await tester.pumpWidget(_app(const Settings()));
      await tester.pumpAndSettle();
      expect(find.text('6:00'), findsNothing);
      expect(find.text('Settling in'), findsNothing);
      final title = tester.getRect(find.text('A quiet fasting timer and a meal camera.'));
      final ring = tester.getRect(find.byKey(const Key('ob-hero')));
      final line = tester.getRect(find.byKey(const Key('ob-welcome-line')));
      final next = tester.getRect(find.byKey(const Key('ob-next')));
      final just = tester.getRect(find.byKey(const Key('ob-just-start')));
      final sign = tester.getRect(find.byKey(const Key('ob-sign-in')));
      final steps = tester.getRect(find.byKey(const Key('ob-steps')));
      expect(title.top, greaterThanOrEqualTo(ring.bottom), reason: 'the title overlaps the ring at ${size.width}');
      expect(title.top - ring.bottom, lessThan(48), reason: 'an empty band sits under the ring at ${size.width}');
      expect(next.top, greaterThanOrEqualTo(line.bottom), reason: 'Continue sits above the line at ${size.width}');
      expect(next.top - line.bottom, lessThan(40), reason: 'Continue is detached from the line at ${size.width}');
      expect(just.top, greaterThanOrEqualTo(next.bottom));
      expect(just.top - next.bottom, lessThan(24));
      expect(sign.top, greaterThanOrEqualTo(just.bottom));
      expect(sign.top - just.bottom, lessThan(16));
      final above = ring.top - steps.bottom;
      final below = size.height - sign.bottom;
      expect((above - below).abs(), lessThan(72), reason: 'welcome is not balanced at ${size.width}');
      await _drop(tester);
    }
  });

  testWidgets('the calorie chart matches the week so far', (tester) async {
    await _surface(tester, const Size(360, 800));
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    for (final day in [DateTime(2026, 11, 30), DateTime(2026, 12, 1), DateTime(2026, 12, 3), DateTime(2026, 12, 4)]) {
      await db.insertMeal(MealRowsCompanion.insert(
        timestamp: DateTime(day.year, day.month, day.day, 13).millisecondsSinceEpoch,
        name: 'Oats',
        calories: 420,
        proteinG: 12,
        carbsG: 50,
        fatG: 8,
      ));
    }
    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true)),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        dbProvider.overrideWithValue(db),
      ],
      child: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: SnapCanvas(
          dark: false,
          child: FTheme(
            data: SnapThemes.light,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ProgressScreen(now: DateTime(2026, 12, 4, 18)),
            ),
          ),
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('This week · Calories'), findsOneWidget);
    expect(find.text('You logged meals on 4 of 5 days so far this week.'), findsOneWidget);
    expect(find.bySemanticsLabel('no log'), findsWidgets);
    expect(find.bySemanticsLabel('upcoming'), findsWidgets);
    await _drop(tester);
  });

  testWidgets('the calorie curve is on the first Progress view at 360', (tester) async {
    await _surface(tester, const Size(360, 800));
    final now = DateTime.now();
    final db = SnapFastDb.memory();
    await db.insertMeal(MealRowsCompanion.insert(timestamp: now.millisecondsSinceEpoch, name: 'Oats', calories: 420, proteinG: 12, carbsG: 50, fatG: 8));
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true), db));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    final curve = tester.getRect(find.byKey(const Key('progress-curve')));
    final nav = tester.getRect(find.byKey(const Key('snap-tab'))).top;
    expect(find.byKey(const Key('insights-lead')), findsOneWidget);
    expect(find.text('This week · Calories'), findsOneWidget);
    expect(curve.top, greaterThanOrEqualTo(0));
    expect(curve.bottom, lessThan(nav));
    expect(curve.height, greaterThan(80));
    await _drop(tester);
  });

  testWidgets('Me keeps every route one tap away under account, body, and extras', (tester) async {
    await _surface(tester, const Size(360, 800));
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('me-account')), findsOneWidget);
    expect(find.byKey(const Key('me-body')), findsOneWidget);
    await _until(tester, find.byKey(const Key('me-extras')));
    expect(find.byKey(const Key('me-extras')), findsOneWidget);
    final list = find.byType(ListView).last;
    tester.state<ScrollableState>(find.descendant(of: list, matching: find.byType(Scrollable))).position.jumpTo(0);
    await tester.pumpAndSettle();
    const titles = [
      'Account & Backup',
      'SnapFast Pro',
      'Fasting & Eating Window',
      'Food & Cuisines',
      'Reminders',
      'Home & reminders',
      'Gentle & Safety',
      'Health & Wear OS',
      'Fasting calendar',
      'Body details',
      'Drinks',
      'Measurements',
      'Coach',
      'Lessons',
      'Starter plan',
      'Appearance',
      'Recipes',
      'Progress report',
      'Circles',
      'Challenges',
      'Privacy',
      'About & Credits',
    ];
    for (final title in titles) {
      await _until(tester, find.text(title));
      expect(find.text(title), findsWidgets, reason: title);
    }
    await _drop(tester);
  });
}

Widget _app(Settings settings, [SnapFastDb? db]) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db ?? SnapFastDb.memory()),
    ],
    child: const SnapFastApp(),
  );
}

Future<void> _surface(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _drop(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _until(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 16 && target.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).last, const Offset(0, -240));
    await tester.pumpAndSettle();
  }
}
