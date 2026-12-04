import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/features/journal_enhancements.dart';
import 'package:snapfast/features/progress_screen.dart';
import 'package:snapfast/features/quick_actions.dart';
import 'package:snapfast/features/snap_enhancements.dart';
import 'package:snapfast/features/today_enhancements.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/loading_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late SnapFastDb db;
  late ProviderContainer container;

  setUp(() {
    db = SnapFastDb.memory();
    container = ProviderContainer(
      overrides: [
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        dbProvider.overrideWithValue(db),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Widget host(Widget child) {
    return UncontrolledProviderScope(
      container: container,
      child: SnapCanvas(
        dark: true,
        child: FTheme(
          data: SnapThemes.dark,
          child: Directionality(textDirection: TextDirection.ltr, child: child),
        ),
      ),
    );
  }

  group('QuickWaterLog', () {
    testWidgets('shows preset amounts and the remainder to the goal', (tester) async {
      await container.read(settingsProvider.notifier).patch((s) => s.copyWith(waterTarget: 2000));
      await db.insertWater(DateTime.now().millisecondsSinceEpoch, 500);
      await tester.pumpWidget(host(const QuickWaterLog()));
      await tester.pump();

      expect(find.text('250 ml'), findsOneWidget);
      expect(find.text('500 ml'), findsOneWidget);
      expect(find.text('1500 ml'), findsOneWidget);
    });

    testWidgets('hides milliliters in gentle mode', (tester) async {
      await container.read(settingsProvider.notifier).patch((s) => s.copyWith(gentle: true, waterTarget: 2000));

      await tester.pumpWidget(host(const QuickWaterLog()));
      await tester.pump();

      expect(find.text('Glass'), findsOneWidget);
      expect(find.text('Bottle'), findsOneWidget);
      expect(find.textContaining('ml'), findsNothing);
    });
  });

  group('RecentMealsQuickLog', () {
    testWidgets('shows each recent meal once', (tester) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.insertMeal(MealRowsCompanion.insert(timestamp: now - 1000, name: 'Oatmeal', calories: 300, proteinG: 10, carbsG: 50, fatG: 5));
      await db.insertMeal(MealRowsCompanion.insert(timestamp: now - 2000, name: 'Coffee', calories: 50, proteinG: 2, carbsG: 5, fatG: 1));
      await db.insertMeal(MealRowsCompanion.insert(timestamp: now - 3000, name: 'Oatmeal', calories: 300, proteinG: 10, carbsG: 50, fatG: 5));

      await tester.pumpWidget(host(const RecentMealsQuickLog(maxItems: 3)));
      await tester.pump();

      expect(find.text('Oatmeal'), findsOneWidget);
      expect(find.text('Coffee'), findsOneWidget);
    });
  });

  group('QuickFastPresets', () {
    testWidgets('starts a 16 hour fast from the preset', (tester) async {
      final clock = DateTime(2026, 12, 3, 11);
      await tester.pumpWidget(host(QuickFastPresets(now: clock)));
      await tester.pump();

      expect(find.text('16 hours'), findsOneWidget);
      expect(find.text('18 hours'), findsOneWidget);
      expect(find.text('20 hours'), findsOneWidget);

      await tester.tap(find.text('16 hours'));
      await tester.pump();

      final settings = container.read(settingsProvider);
      expect(settings.protocolId, '16:8');
      expect(settings.activeFastStartMs, clock.millisecondsSinceEpoch);
    });

    testWidgets('stays hidden in gentle mode', (tester) async {
      await container.read(settingsProvider.notifier).patch((s) => s.copyWith(gentle: true));
      await tester.pumpWidget(host(const QuickFastPresets()));
      await tester.pump();
      expect(find.text('16 hours'), findsNothing);
    });
  });

  group('FastTimeAdjust', () {
    testWidgets('moves the fast start earlier by 15 minutes', (tester) async {
      final clock = DateTime(2026, 12, 3, 11);
      final start = clock.subtract(const Duration(hours: 2)).millisecondsSinceEpoch;
      await container.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: start));

      await tester.pumpWidget(host(FastTimeAdjust(now: clock)));
      await tester.pump();

      expect(find.textContaining('Started'), findsOneWidget);
      await tester.tap(find.text('−15 m'));
      await tester.pump();

      expect(container.read(settingsProvider).activeFastStartMs, start - 15 * 60000);
    });
  });

  group('HydrationProgress', () {
    testWidgets('shows the share still to drink', (tester) async {
      await container.read(settingsProvider.notifier).patch((s) => s.copyWith(waterTarget: 2000));
      await tester.pumpWidget(host(const HydrationProgress(drunk: 1000, target: 2000)));
      await tester.pump();

      expect(find.text('Hydration'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('1000 ml to go'), findsOneWidget);
    });

    testWidgets('hides the figures in gentle mode', (tester) async {
      await container.read(settingsProvider.notifier).patch((s) => s.copyWith(gentle: true, waterTarget: 2000));
      await tester.pumpWidget(host(const HydrationProgress(drunk: 1000, target: 2000)));
      await tester.pump();

      expect(find.text('Hydration'), findsOneWidget);
      expect(find.text('50%'), findsNothing);
      expect(find.text('1000 ml to go'), findsNothing);
    });
  });

  group('Journal filters', () {
    test('keeps a name match and a macro match', () {
      final now = DateTime(2026, 12, 3).millisecondsSinceEpoch;
      final meals = [
        MealRow(id: 1, timestamp: now, name: 'Chicken salad', calories: 400, proteinG: 30, carbsG: 10, fatG: 12, photoPath: null, withinWindow: true, source: 'manual', itemsJson: ''),
        MealRow(id: 2, timestamp: now, name: 'Beef tacos', calories: 500, proteinG: 25, carbsG: 40, fatG: 20, photoPath: null, withinWindow: true, source: 'manual', itemsJson: ''),
        MealRow(id: 3, timestamp: now, name: 'Rice', calories: 200, proteinG: 4, carbsG: 40, fatG: 1, photoPath: null, withinWindow: true, source: 'manual', itemsJson: ''),
      ];

      expect(filterJournalMeals(meals, query: 'beef').map((m) => m.name), ['Beef tacos']);
      expect(filterJournalMeals(meals, highProtein: true, lowCarb: true).map((m) => m.name), ['Chicken salad']);
      expect(filterJournalMeals(meals).length, 3);
    });

    testWidgets('search chip is on the filter bar', (tester) async {
      await tester.pumpWidget(host(JournalFilterBar(
        query: '',
        highProtein: false,
        lowCarb: false,
        showMacros: true,
        onSearch: () {},
        onToggleProtein: () {},
        onToggleCarb: () {},
        onClear: () {},
      )));
      await tester.pump();
      expect(find.text('Search meals'), findsOneWidget);
      expect(find.text('High protein'), findsOneWidget);
      expect(find.text('Low carb'), findsOneWidget);
    });
  });

  group('Progress copy', () {
    test('gentle and faith stay free of scores', () {
      expect(
        progressInsight(gentle: true, faith: false, metric: 0, series: const [100, 200]),
        'Every day in this stretch has a log.',
      );
      expect(progressInsight(gentle: true, faith: false, metric: 0, series: const [100, 200]).contains(RegExp(r'\d')), isFalse);
      expect(
        progressInsight(gentle: false, faith: true, metric: 1, series: const [1, 4]),
        'Every day in this stretch has a log.',
      );
      expect(
        progressInsight(gentle: false, faith: false, metric: 2, series: const [500, 800]),
        'You logged water on 2 of 2 days in this stretch.',
      );
      expect(
        progressInsight(gentle: false, faith: false, metric: 0, series: const [0, 0, 420, 0, 0, 0, 0]),
        'You logged meals on 1 of 7 days this week.',
      );
      expect(
        progressInsight(gentle: false, faith: false, metric: 0, series: const [420, 420, 0, 420, 420, 0, 0], through: 5),
        'You logged meals on 4 of 5 days so far this week.',
      );
      expect(
        progressInsight(gentle: true, faith: false, metric: 0, series: const [0, 0, 0, 0, 0, 0, 0], through: 4),
        'Nothing is logged so far this week.',
      );
      expect(progressInsight(gentle: true, faith: false, metric: 0, series: const [420, 0, 0, 0, 0, 0, 0], through: 5).contains(RegExp(r'\d')), isFalse);
    });
  });

  group('Snap states', () {
    testWidgets('analysis loading keeps the plate message', (tester) async {
      await tester.pumpWidget(host(const SnapAnalyzingState()));
      await tester.pump();
      expect(find.text('Reading the plate. This usually takes a few seconds.'), findsOneWidget);
    });

    testWidgets('error card retries', (tester) async {
      var retried = 0;
      await tester.pumpWidget(host(SnapErrorState(
        message: 'Barcode lookup failed.',
        onRetry: () => retried++,
      )));
      await tester.pump();
      expect(find.text('Barcode lookup failed.'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(retried, 1);
    });

    testWidgets('empty state offers the next action', (tester) async {
      var opened = 0;
      await tester.pumpWidget(host(SnapEmptyState(
        message: 'Nothing logged this day.',
        actionLabel: 'Snap a meal',
        onAction: () => opened++,
      )));
      await tester.pump();
      await tester.tap(find.text('Snap a meal'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(opened, 1);
    });
  });
}
