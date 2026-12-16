import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/challenges.dart';
import 'package:snapfast/domain/day.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/features/challenges_page.dart';
import 'package:snapfast/features/journal_screen.dart';
import 'package:snapfast/features/progress_screen.dart';
import 'package:snapfast/features/report_page.dart';
import 'package:snapfast/features/today_screen.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/chrome.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late tz.Location ny;

  setUpAll(() {
    tzdata.initializeTimeZones();
    ny = tz.getLocation('America/New_York');
  });

  test('a calendar step keeps the spring-forward day a 24-hour step drops', () {
    final clock = tz.TZDateTime(ny, 2026, 3, 10);
    expect(DayKey.shift(clock, -2).day, 8);
    expect(DayKey.shiftDate(clock, -2), DateTime(2026, 3, 8));
    expect(clock.subtract(const Duration(days: 2)).day, 7, reason: '24 hours before 10 March midnight is still 7 March');
    final days = [for (var i = 4; i >= 0; i--) DayKey.shiftDate(clock, -i).day];
    expect(days, [6, 7, 8, 9, 10]);
  });

  test('the day after a fall-back midnight is the next civil day', () {
    final start = tz.TZDateTime(ny, 2026, 11, 1);
    final cells = [for (var i = 0; i < 7; i++) DayKey.shift(start, i).day];
    expect(cells, [1, 2, 3, 4, 5, 6, 7]);
    expect(cells.toSet(), hasLength(7));
    expect(start.add(const Duration(days: 1)).day, 1, reason: 'adding 24 hours stays on 1 November');
  });

  test('chart columns keep the civil day that holds the meal across spring-forward', () {
    final clock = tz.TZDateTime(ny, 2026, 3, 10, 15);
    final rows = [
      for (final day in [6, 7, 8, 9, 10])
        (ms: tz.TZDateTime(ny, 2026, 3, day, 12).millisecondsSinceEpoch, value: day),
    ];
    expect(DayKey.sum(rows, clock, 5), [6, 7, 8, 9, 10]);
  });

  test('a Monday week stays seven civil days across the fall-back Sunday', () {
    final week = FastingEngine.calendarWeek(tz.TZDateTime(ny, 2026, 11, 1, 12));
    expect(week.map(DayKey.of).toList(), [
      DayKey.of(DateTime(2026, 10, 26)),
      DayKey.of(DateTime(2026, 10, 27)),
      DayKey.of(DateTime(2026, 10, 28)),
      DayKey.of(DateTime(2026, 10, 29)),
      DayKey.of(DateTime(2026, 10, 30)),
      DayKey.of(DateTime(2026, 10, 31)),
      DayKey.of(DateTime(2026, 11, 1)),
    ]);
  });

  testWidgets('the heat strip keeps 8 March when the range ends 10 March', (tester) async {
    final clock = tz.TZDateTime(ny, 2026, 3, 10);
    await tester.pumpWidget(_host(ProgressScreen(now: clock)));
    await tester.pump();
    final strip = tester.widget<HeatStrip>(find.byType(HeatStrip, skipOffstage: false));
    expect(strip.days.map((day) => day.day).toList(), [4, 5, 6, 7, 8, 9, 10]);
    await _drop(tester);
  });

  testWidgets('journal chips show 8 March two days before 10 March', (tester) async {
    final clock = tz.TZDateTime(ny, 2026, 3, 10);
    await tester.pumpWidget(_host(JournalScreen(now: clock)));
    await tester.pump();
    final numbers = [
      for (var i = 0; i < 7; i++)
        tester.widget<Text>(find.descendant(of: find.byKey(Key('journal-day-$i')), matching: find.byType(Text)).at(1)).data,
    ];
    expect(numbers, ['10', '9', '8', '7', '6', '5', '4']);
    await _drop(tester);
  });

  testWidgets('yesterday on 9 March is the pebble from 8 March', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final unlocked = tz.TZDateTime(ny, 2026, 3, 8, 12);
    await db.unlockMilestone('first_fast', unlocked.millisecondsSinceEpoch);
    await tester.pumpWidget(_host(
      TodayScreen(now: tz.TZDateTime(ny, 2026, 3, 9, 9)),
      db: db,
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('A quiet step from yesterday'), findsOneWidget);
    expect(find.text('The first fast is kept. Brushed is ready in Appearance.'), findsOneWidget);
    await _drop(tester);
  });

  testWidgets('a challenge cell steps onto the next civil day after the fall-back', (tester) async {
    final start = tz.TZDateTime(ny, 2026, 11, 1);
    final plan = GentleChallenge(
      kind: ChallengeKind.water,
      days: 7,
      start: start,
      marked: const {},
    );
    final store = MemorySettingsStore();
    await tester.pumpWidget(_host(
      ChallengesPage(now: start),
      settings: Settings(onboarded: true, healthAck: true, challengePlan: plan.encode()),
      store: store,
    ));
    await tester.pump();
    await tester.tap(find.byKey(const Key('challenge-day-1')));
    await tester.pump();
    final saved = GentleChallenge.decode(store.saved!.challengePlan)!;
    expect(saved.marked, {'2026-11-02'});
    await _drop(tester);
  });

  testWidgets('the report range starts on the civil day, not 24-hour steps before it', (tester) async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await db.insertMeal(MealRowsCompanion.insert(
      timestamp: DateTime(2026, 3, 4, 2).millisecondsSinceEpoch,
      name: 'Early oats',
      calories: 120,
      proteinG: 4,
      carbsG: 20,
      fatG: 2,
    ));
    await db.insertMeal(MealRowsCompanion.insert(
      timestamp: DateTime(2026, 3, 3, 12).millisecondsSinceEpoch,
      name: 'Yesterday soup',
      calories: 80,
      proteinG: 3,
      carbsG: 10,
      fatG: 1,
    ));
    await tester.pumpWidget(_host(
      ReportPage(now: tz.TZDateTime(ny, 2026, 3, 10, 15)),
      db: db,
    ));
    await tester.pump();
    expect(find.text('1 meal'), findsOneWidget);
    await _drop(tester);
  });
}

Widget _host(Widget child, {SnapFastDb? db, Settings settings = const Settings(onboarded: true, healthAck: true, haptics: false), SettingsStore? store}) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(store ?? MemorySettingsStore()),
      dbProvider.overrideWithValue(db ?? SnapFastDb.memory()),
    ],
    child: MaterialApp(
      theme: ThemeData.dark(),
      home: SnapPaletteScope(
        palette: SnapPalette.sage,
        child: SnapCanvas(
          dark: true,
          child: FTheme(data: SnapThemes.dark, child: child),
        ),
      ),
    ),
  );
}

Future<void> _drop(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}
