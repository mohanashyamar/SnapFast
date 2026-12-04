import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/app_shortcut.dart';
import 'package:snapfast/domain/export.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/home_status.dart';
import 'package:snapfast/domain/presets.dart';
import 'package:snapfast/domain/week_insight.dart';
import 'package:snapfast/features/me_pages.dart';
import 'package:snapfast/platform/reminders.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/check_in_banner.dart';
import 'package:snapfast/widgets/chrome.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('schema 5 stores a check-in and a v4 file gains the table', () async {
    final fresh = SnapFastDb.memory();
    addTearDown(fresh.close);
    expect(fresh.schemaVersion, 5);
    await fresh.insertCheckIn(20, 'meal', 9);
    final row = (await fresh.allCheckIns()).single;
    expect(row.kind, 'meal');
    expect(row.level, 5);

    final upgraded = SnapFastDb(NativeDatabase.memory(setup: (raw) {
      raw.execute('PRAGMA user_version = 4');
    }));
    addTearDown(upgraded.close);
    await upgraded.insertCheckIn(30, 'fast', 3);
    expect((await upgraded.allCheckIns()).single.kind, 'fast');
    expect((await upgraded.allCheckIns()).single.level, 3);
  });

  test('presets keep colon ids and the weekly plan reminds early', () {
    expect(PresetBook.readDay('1=16:8;2=14:10', 1), '16:8');
    expect(PresetBook.readDay('1=16:8;2=14:10', 2), '14:10');
    final saved = PresetBook.addSaved('', fastHours: 15, eatStartMinute: 11 * 60);
    expect(saved, 's1|Saved|15|660');
    final first = PresetBook.cycleDay('', saved, 1);
    expect(PresetBook.readDay(first, 1), '12:12');
    expect(PresetBook.readDay(PresetBook.cycleDay(first, saved, 1), 1), '14:10');
    final friday = DateTime(2026, 12, 4, 9);
    final planned = ReminderWindow.resolve(
      weekPlanOn: true,
      weekPlan: '5=14:10',
      savedPresets: '',
      eatingStartMinute: 8 * 60,
      fastHours: 16,
      now: friday,
    );
    expect(planned.lead, 15);
    expect(planned.fastHours, 14);
    expect(planned.eatStart, 10 * 60);
    final passed = ReminderWindow.resolve(
      weekPlanOn: true,
      weekPlan: '5=14:10',
      savedPresets: '',
      eatingStartMinute: 8 * 60,
      fastHours: 16,
      now: DateTime(2026, 12, 4, 11),
    );
    expect(passed.lead, 15);
    expect(passed.fastHours, 16);
    expect(passed.eatStart, 8 * 60);
    final off = ReminderWindow.resolve(
      weekPlanOn: false,
      weekPlan: '5=14:10',
      savedPresets: saved,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      now: friday,
    );
    expect(off.lead, 0);
    expect(off.eatStart, 12 * 60);

    final plain = ReminderPlanner.plan(
      now: friday,
      remindersOn: true,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      activeFastStartMs: 0,
      targetHours: 0,
      hydration: false,
      ramadan: false,
    );
    final early = ReminderPlanner.plan(
      now: friday,
      remindersOn: true,
      eatingStartMinute: 12 * 60,
      fastHours: 16,
      activeFastStartMs: 0,
      targetHours: 0,
      hydration: false,
      ramadan: false,
      leadMinutes: 15,
    );
    expect(plain.first.body, 'Your eating window is open. A meal photo is there if you want it.');
    expect(early.first.body, 'The eating window opens soon. A meal is there if you want it.');
    expect(early[1].body, 'The eating window closes soon. The fast can continue quietly.');
    expect(early.first.when, plain.first.when.subtract(const Duration(minutes: 15)));
  });

  test('weekly insight stays humble and hides numbers in Gentle and Faith', () {
    final clock = DateTime(2026, 12, 4, 15);
    int day(int offset, int hour) => DateTime(2026, 12, 4, hour).subtract(Duration(days: offset)).millisecondsSinceEpoch;
    final notes = [
      (atMs: day(0, 14), level: 5),
      (atMs: day(1, 15), level: 5),
      (atMs: day(2, 8), level: 2),
      (atMs: day(3, 9), level: 2),
    ];
    final meals = [day(0, 14), day(1, 15), day(2, 8), day(3, 9)];
    final line = WeekInsight.line(notes: notes, mealTimes: meals, gentle: false, faith: false, clock: clock);
    expect(line, 'You tend to feel more energetic on days you break your fast after 1 PM.');
    final gentle = WeekInsight.line(notes: notes, mealTimes: meals, gentle: true, faith: false, clock: clock);
    final faith = WeekInsight.line(notes: notes, mealTimes: meals, gentle: false, faith: true, clock: clock);
    expect(gentle, 'You tend to feel more energetic on days you open the window later.');
    expect(faith, gentle);
    expect(RegExp(r'\d').hasMatch(gentle), isFalse);
    final earlier = WeekInsight.line(
      notes: [
        (atMs: day(0, 8), level: 5),
        (atMs: day(1, 9), level: 5),
        (atMs: day(2, 15), level: 2),
        (atMs: day(3, 16), level: 2),
      ],
      mealTimes: [day(0, 8), day(1, 9), day(2, 15), day(3, 16)],
      gentle: false,
      faith: false,
      clock: clock,
    );
    expect(earlier, 'You tend to feel more energetic on days you break your fast earlier in the day.');
    final quiet = WeekInsight.line(notes: [(atMs: day(0, 12), level: 3)], mealTimes: const [], gentle: false, faith: false, clock: clock);
    expect(quiet, 'A few more check-ins will show a quiet pattern, when you want one.');
    for (final sentence in [line, gentle, faith, earlier, quiet]) {
      final lower = sentence.toLowerCase();
      expect(lower, isNot(contains('should')));
      expect(lower, isNot(contains('must')));
      expect(lower, isNot(contains('doctor')));
      expect(lower, isNot(contains('ketosis')));
      expect(lower, isNot(contains('autophagy')));
      expect(lower, isNot(contains('diagnos')));
    }
  });

  test('the home widget hides the clock in Gentle and stages in Faith', () {
    final eating = HomeStatus.text(
      gentle: false,
      faith: false,
      cap: false,
      eating: true,
      fastingOff: false,
      stage: Stage.ketosis,
      elapsed: '3:10',
    );
    expect(eating.title, 'Eating window');
    expect(eating.detail, isEmpty);
    final gentle = HomeStatus.text(
      gentle: true,
      faith: false,
      cap: true,
      eating: false,
      fastingOff: false,
      stage: Stage.ketosis,
      elapsed: '16:00',
    );
    expect(gentle.title, 'Fasting');
    expect(gentle.detail, isEmpty);
    expect(gentle.title, isNot(contains('Ketosis')));
    final faith = HomeStatus.text(
      gentle: false,
      faith: true,
      cap: false,
      eating: false,
      fastingOff: false,
      stage: Stage.fatBurn,
      elapsed: '12:00',
    );
    expect(faith.title, 'Fasting');
    expect(faith.detail, isEmpty);
    expect('${faith.title} ${faith.detail}', isNot(contains('Fat burn')));
    final open = HomeStatus.text(
      gentle: false,
      faith: false,
      cap: false,
      eating: false,
      fastingOff: false,
      stage: Stage.fatBurn,
      elapsed: HomeStatus.clock(12.5),
    );
    expect(open.title, 'Fat burn');
    expect(open.detail, '12:30');
  });

  test('the CSV archive includes fasts, meals, water, weight, and check-ins', () async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await db.insertMeal(MealRowsCompanion.insert(timestamp: 1, name: 'Soup', calories: 80, proteinG: 4, carbsG: 8, fatG: 2));
    await db.insertFast(FastRowsCompanion.insert(startMs: 2, endMs: const Value(3), targetHours: 16, protocolId: '16:8'));
    await db.insertWater(4, 250);
    await db.insertWeight(5, 70.5);
    await db.insertCheckIn(6, 'meal', 4);
    final archive = LocalExport.archive(
      meals: await db.allMeals(),
      fasts: await db.allFasts(),
      water: await db.allWater(),
      weights: await db.allWeights(),
      checkIns: [(atMs: 6, kind: 'meal', level: 4, word: CheckFaces.word(4))],
    );
    expect(archive, contains('Soup'));
    expect(archive, contains('16:8'));
    expect(archive, contains(',250'));
    expect(archive, contains('70.5'));
    expect(archive, contains('Bright'));
    expect(LocalExport.checkInsCsv([(atMs: 6, kind: 'meal', level: 4, word: 'Bright')]), contains('time,kind,level,word'));
  });

  test('shortcut names map to the four actions', () {
    expect(SnapShortcuts.parse('start'), SnapShortcut.start);
    expect(SnapShortcuts.parse('end'), SnapShortcut.end);
    expect(SnapShortcuts.parse('snap'), SnapShortcut.snap);
    expect(SnapShortcuts.parse('water'), SnapShortcut.water);
    expect(SnapShortcuts.parse(''), isNull);
    expect(SnapShortcuts.parse(null), isNull);
  });

  testWidgets('new screens stay inside 320 and 360 at 1x and 2x', (tester) async {
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final db = SnapFastDb.memory();
    addTearDown(db.close);

    Widget fasting(Settings settings) {
      final router = GoRouter(
        initialLocation: '/fasting',
        routes: [
          GoRoute(
            path: '/fasting',
            builder: (_, _) => SnapCanvas(
              dark: true,
              child: FTheme(data: SnapThemes.dark, child: const FastingSettingsPage()),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      return ProviderScope(
        overrides: [
          settingsSeedProvider.overrideWithValue(settings),
          settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
          dbProvider.overrideWithValue(db),
        ],
        child: MaterialApp.router(theme: ThemeData.dark(), routerConfig: router),
      );
    }

    Future<void> frames() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    Widget banner() {
      return ProviderScope(
        overrides: [
          settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true)),
          settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
          dbProvider.overrideWithValue(db),
        ],
        child: WidgetsApp(
          color: const Color(0xFF000000),
          onGenerateRoute: (settings) => PageRouteBuilder<void>(
            settings: settings,
            pageBuilder: (_, _, _) => SnapCanvas(
              dark: true,
              child: FTheme(
                data: SnapThemes.dark,
                child: const Directionality(textDirection: TextDirection.ltr, child: _BannerHost()),
              ),
            ),
          ),
        ),
      );
    }

    for (final size in const [Size(320, 568), Size(360, 640)]) {
      await tester.binding.setSurfaceSize(size);
      for (final scale in const [1.0, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        final label = '${size.width.toInt()}x${size.height.toInt()} at ${scale}x';
        await tester.pumpWidget(fasting(const Settings(onboarded: true, healthAck: true, weekPlanOn: true)));
        await frames();
        expect(tester.takeException(), isNull, reason: 'Fasting $label');
        await tester.scrollUntilVisible(find.text('Weekly reminders'), 160);
        await frames();
        expect(tester.takeException(), isNull, reason: 'Fasting reminders $label');
        expect(find.text('Weekly reminders'), findsOneWidget);
        expect(find.byKey(const Key('week-day-1')), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Faith fasting times'), 200);
        await frames();
        expect(tester.takeException(), isNull, reason: 'Fasting scrolled $label');
        await tester.pumpWidget(banner());
        await frames();
        await tester.tap(find.byKey(const Key('offer-fast')));
        await frames();
        expect(tester.takeException(), isNull, reason: 'Check-in $label');
        expect(find.text('How did the fast feel?'), findsOneWidget);
        expect(find.text('Optional. It is not a score.'), findsOneWidget);
      }
    }

    tester.platformDispatcher.textScaleFactorTestValue = 1;
    await tester.binding.setSurfaceSize(const Size(360, 640));
    await tester.pumpWidget(banner());
    await frames();
    await tester.tap(find.byKey(const Key('offer-fast')));
    await frames();
    await tester.tap(find.byKey(const Key('check-face-4')));
    await frames();
    expect((await db.allCheckIns()).single.level, 4);
    expect(find.text('How did the fast feel?'), findsNothing);

    await tester.pumpWidget(fasting(const Settings(onboarded: true, healthAck: true, gentle: true, gentleSupport: true)));
    await frames();
    expect(tester.widget<PillButton>(find.byKey(const Key('preset-18:6'))).enabled, isFalse);
    expect(find.text('18:6'), findsNothing);
    expect(find.text('Longer'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}

class _BannerHost extends ConsumerWidget {
  const _BannerHost();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        const CheckInBanner(),
        TapTarget(
          key: const Key('offer-fast'),
          onTap: () => ref.read(checkInOfferProvider.notifier).ask('fast'),
          child: const Text('Offer'),
        ),
      ],
    );
  }
}
