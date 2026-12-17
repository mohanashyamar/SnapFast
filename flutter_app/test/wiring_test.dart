import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/vision.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/chrome.dart';
import 'package:snapfast/widgets/meal_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('missed days stay slate and handlers are not empty closures', () {
    expect(HeatStrip.colorOf(DayMark.miss), SnapTokens.pause);
    expect(HeatStrip.colorOf(DayMark.miss), isNot(SnapTokens.error));
    expect(HeatStrip.colorOf(DayMark.pause), SnapTokens.pause);
    expect(HeatStrip.colorOf(DayMark.good), SnapTokens.fasting);

    final dead = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final text = entity.readAsStringSync();
      for (final pattern in ['onPress: () {}', 'onTap: () {}', 'onPressed: () {}', 'onChange: (_) {}']) {
        if (text.contains(pattern)) dead.add('${entity.path} $pattern');
      }
    }
    expect(dead, isEmpty);
  });

  testWidgets('water, protocol, theme, eating window, and backup write live state', (tester) async {
    final harness = _Harness(const Settings(onboarded: true));
    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();

    await _reveal(tester, find.byKey(const Key('water-250')));
    await tester.tap(find.byKey(const Key('water-250')));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const Key('water-250')));
    await tester.pumpAndSettle();
    final water = await harness.db.allWater();
    expect(water.map((row) => row.ml).toList(), [500, 250]);

    await _top(tester);
    await tester.tap(find.byKey(const Key('protocol-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OMAD'));
    await tester.pumpAndSettle();
    expect(harness.store.saved?.protocolId, 'OMAD');

    await _top(tester);
    await _reveal(tester, find.text('Open timer'));
    await tester.tap(find.text('Open timer'));
    await tester.pumpAndSettle();
    expect(find.text('Timer'), findsWidgets);
    await _reveal(tester, find.text('Start fast'));
    await tester.tap(find.text('Start fast'));
    await tester.pumpAndSettle();
    final started = harness.store.saved?.activeFastStartMs ?? 0;
    expect(started, greaterThan(0));
    await tester.tap(find.text('−1 h'));
    await tester.pumpAndSettle();
    expect(harness.store.saved?.activeFastStartMs, started - 3600000);
    await tester.tap(find.text('End fast'));
    await tester.pumpAndSettle();
    expect(harness.store.saved?.activeFastStartMs, 0);
    expect(await harness.db.allFasts(), hasLength(1));

    await tester.tap(find.byIcon(FLucideIcons.chevronLeft));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('Appearance'));
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('theme-light')));
    await tester.pumpAndSettle();
    expect(harness.store.saved?.theme, 'light');
    await tester.tap(find.byIcon(FLucideIcons.chevronLeft));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('Fasting & Eating Window'));
    await tester.tap(find.text('Fasting & Eating Window'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('+1 h'));
    await tester.tap(find.text('+1 h'));
    await tester.pumpAndSettle();
    expect(harness.store.saved?.eatingStartMinute, 13 * 60);
    await tester.tap(find.byIcon(FLucideIcons.chevronLeft));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('Account & Backup'));
    await tester.tap(find.text('Account & Backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('backup-upload')));
    await tester.pumpAndSettle();
    expect(find.text('Backup is offline. This build has no account set up.'), findsOneWidget);

    await _finish(tester);
  });

  testWidgets('journal day switch, re-log, edit, and custom food write Drift', (tester) async {
    final harness = _Harness(const Settings(onboarded: true));
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await harness.db.insertMeal(MealRowsCompanion.insert(
      timestamp: yesterday.millisecondsSinceEpoch,
      name: 'Yesterday rice',
      calories: 180,
      proteinG: 4,
      carbsG: 40,
      fatG: 1,
      itemsJson: const Value('[{"name":"Rice","grams":100,"kcal":180,"p":4,"c":40,"f":1,"known":true}]'),
    ));
    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Journal'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing logged this day.'), findsOneWidget);
    await tester.tap(find.text('Yesterday'));
    await tester.pumpAndSettle();
    expect(find.text('Yesterday rice'), findsWidgets);
    expect(find.text('Nothing logged this day.'), findsNothing);

    await _reveal(tester, find.text('Log again'));
    await tester.tap(find.text('Log again'));
    await tester.pumpAndSettle();
    expect(await harness.db.allMeals(), hasLength(2));

    await tester.tap(find.text('Edit items'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('+'));
    await tester.tap(find.text('+'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('Add'));
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect((await harness.db.allMeals()).any((meal) => meal.itemsJson.contains('"grams":110')), isTrue);

    await _top(tester);
    await tester.tap(find.text('+ Custom food'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('Save custom food'));
    await tester.enterText(find.byType(EditableText).first, 'Yogurt');
    await tester.tap(find.text('Save custom food'));
    await tester.pumpAndSettle();
    expect((await harness.db.allCustomFoods()).single.name, 'Yogurt');
    await _reveal(tester, find.text('Log'));
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect((await harness.db.allMeals()).any((meal) => meal.name == 'Yogurt'), isTrue);

    await _finish(tester);
  });

  testWidgets('30 day progress refreshes only when premium is on', (tester) async {
    final locked = _Harness(const Settings(onboarded: true));
    await tester.pumpWidget(locked.app);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('30D'));
    await tester.tap(find.text('30D'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.byKey(const Key('heat-strip')));
    expect(find.byKey(const Key('heat-6')), findsOneWidget);
    expect(find.byKey(const Key('heat-29')), findsNothing);
    await _finish(tester);

    final open = _Harness(const Settings(onboarded: true, premium: true));
    await tester.pumpWidget(open.app);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('30D'));
    await tester.tap(find.text('30D'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.byKey(const Key('heat-29')));
    expect(find.byKey(const Key('heat-29')), findsOneWidget);
    await _finish(tester);
  });

  testWidgets('meal editor grams, portion, oil, and rename reach the save callback', (tester) async {
    MealEstimate? saved;
    await tester.pumpWidget(_editor((estimate) => saved = estimate));
    await tester.pumpAndSettle();
    await _reveal(tester, find.byType(EditableText).first);
    await tester.enterText(find.byType(EditableText).first, 'Steamed rice');
    await _reveal(tester, find.text('Add'));
    await tester.tap(find.text('Add'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(saved!.name, 'Steamed rice');
    expect(saved!.forLog().any((item) => item.name == 'Added oil'), isFalse);

    await tester.tap(find.text('2×'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Little'));
    await tester.pump(const Duration(milliseconds: 200));
    await _reveal(tester, find.text('+'));
    await tester.tap(find.text('+'));
    await tester.pump(const Duration(milliseconds: 200));
    await _reveal(tester, find.text('Add'));
    await tester.tap(find.text('Add'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(saved!.portion, 2);
    expect(saved!.items.single.grams, 110);
    expect(saved!.fatAnswered, isTrue);
    expect(saved!.forLog().any((item) => item.name == 'Added oil'), isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('onboarding writes the computed targets', (tester) async {
    final harness = _Harness(const Settings());
    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ob-steps')), findsOneWidget);
    await tester.tap(find.byKey(const Key('ob-just-start')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ob-ack')));
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      if (find.text('Start').hitTestable().evaluate().isNotEmpty) break;
      await tester.tap(find.byKey(const Key('ob-next')));
      await tester.pumpAndSettle();
    }
    await _reveal(tester, find.text('Start'));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('fast-center')),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    // A drag that ends on a button leaves Forui's short press timer.
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('fast-center')), findsOneWidget);
    expect(harness.store.saved?.onboarded, isTrue);
    expect(harness.store.saved?.calorieTarget, greaterThan(1200));
    await _finish(tester);
  });

  testWidgets('skipping the body step stores no placeholder weight, height, or age', (tester) async {
    final harness = _Harness(const Settings());
    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ob-just-start')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ob-ack')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ob-next')));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('Skip'));
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('Start'));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    final saved = harness.store.saved;
    expect(saved?.onboarded, isTrue);
    expect(saved?.weightKg, null);
    expect(saved?.heightCm, null);
    expect(saved?.age, null);
    expect(saved?.hasBody, isFalse);
    expect(saved?.toJson().containsKey('wKg'), isFalse);
    expect(saved?.calorieTarget, 2000);
    await _finish(tester);
  });
}

class _Harness {
  _Harness(this.settings) : db = SnapFastDb.memory(), store = MemorySettingsStore();

  final Settings settings;
  final SnapFastDb db;
  final MemorySettingsStore store;

  Widget get app => ProviderScope(
        overrides: [
          settingsSeedProvider.overrideWithValue(settings),
          settingsStoreProvider.overrideWithValue(store),
          dbProvider.overrideWithValue(db),
        ],
        child: const SnapFastApp(),
      );
}

Widget _editor(ValueChanged<MealEstimate> onSave) {
  return WidgetsApp(
    color: const Color(0xFF000000),
    onGenerateRoute: (settings) => PageRouteBuilder<void>(
      settings: settings,
      pageBuilder: (context, _, _) => FTheme(
        data: SnapThemes.dark,
        child: MealEditor(
          draft: MealDraft(
            estimate: const MealEstimate(
              items: [MealItem(name: 'Rice', grams: 100, kcal: 180, p: 4, c: 40, f: 1)],
              confidence: 0.9,
              source: 'test',
            ),
          ),
          gentle: false,
          onSave: (edit) => onSave(edit.estimate),
        ),
      ),
    ),
  );
}

Future<void> _top(WidgetTester tester) async {
  final vertical = find.byWidgetPredicate((widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down);
  if (vertical.evaluate().isEmpty) return;
  tester.state<ScrollableState>(vertical.first).position.jumpTo(0);
  await tester.pumpAndSettle();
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

Future<void> _finish(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pumpWidget(const SizedBox());
  // A drag can leave Forui's press timer (100 ms) pending. One millisecond
  // does not fire it, and the binding then fails the test.
  await tester.pump(const Duration(milliseconds: 250));
}
