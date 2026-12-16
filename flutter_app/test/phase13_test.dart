import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/food_api.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/measures.dart';
import 'package:snapfast/domain/progress_report.dart';
import 'package:snapfast/domain/recipes.dart';
import 'package:snapfast/domain/trend.dart';
import 'package:snapfast/domain/vision.dart';
import 'package:snapfast/features/measures_page.dart';
import 'package:snapfast/features/progress_screen.dart';
import 'package:snapfast/features/recipes_page.dart';
import 'package:snapfast/features/report_page.dart';
import 'package:snapfast/platform/report_pdf.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('the smoothed line settles, eases, and lifts without digits in gentle', () {
    final flat = TrendLine.ema([70, 70.1, 69.9, 70]);
    expect(TrendLine.logged(flat).length, 4);
    expect(TrendLine.tone(flat, gentle: true), 'The smoothed line is settling.');
    expect(TrendLine.tone(flat, gentle: true), isNot(contains(RegExp(r'\d'))));
    final down = TrendLine.ema([80, 78, 74, 70]);
    expect(TrendLine.tone(down, gentle: false), 'The smoothed line is easing down.');
    expect(TrendLine.tone(TrendLine.ema([70, 74, 78, 82]), gentle: true), 'The smoothed line is lifting a little.');
    expect(TrendLine.tone(TrendLine.ema([0, 0]), gentle: true), isNot(contains(RegExp(r'\d'))));
    expect(ChartCopy.legendGentle, isNot(contains(RegExp(r'\d'))));
    expect(ChartCopy.sameGentle, isNot(contains(RegExp(r'\d'))));
  });

  test('fiber, sugar, and sodium come from a label, a model, and a custom item', () {
    final food = PackagedFood.parse({
      'product_name': 'Oats',
      'nutriments': {'energy-kcal_100g': 370, 'proteins_100g': 13, 'carbohydrates_100g': 60, 'fat_100g': 7, 'fiber_100g': 10, 'sugars_100g': 1, 'sodium_100g': 0.01},
    }, '123456');
    final item = food!.item(50);
    expect(item.fiber, closeTo(5, 0.01));
    expect(item.sugar, closeTo(0.5, 0.01));
    expect(item.sodium, closeTo(5, 0.01));

    final parsed = VisionMealParser.parse(jsonEncode({
      'is_food': true,
      'confidence': 0.9,
      'items': [
        {'name': 'Rice', 'grams': 100, 'calories': 130, 'protein_g': 3, 'carbs_g': 28, 'fat_g': 0.3, 'fiber_g': 1.5, 'sugar_g': 0.2, 'sodium_mg': 2},
      ],
    }));
    expect(parsed.fiberG, closeTo(1.5, 0.01));
    expect(parsed.sugarG, closeTo(0.2, 0.01));
    expect(parsed.sodiumMg, closeTo(2, 0.01));
    expect(parsed.items.single.scaleTo(200).fiber, closeTo(3, 0.01));
  });

  test('recipes filter by the existing diet tags and the plan builds a quiet list', () {
    final book = RecipeBook.parse(File('assets/recipes.json').readAsStringSync());
    expect(book.recipes.length, greaterThanOrEqualTo(40));
    expect(book.recipes.where((recipe) => recipe.breakFast).length, greaterThanOrEqualTo(15));
    expect(book.recipes.where((recipe) => !recipe.breakFast).length, greaterThanOrEqualTo(15));
    final raw = File('assets/recipes.json').readAsStringSync().toLowerCase();
    for (final word in ['cure', 'detox', 'burn fat', 'lose weight', 'clinical', 'treatment', 'ketosis']) {
      expect(raw.contains(word), isFalse, reason: word);
    }
    expect(book.visible({'no_pork'}).any((recipe) => recipe.tags.contains('pork')), isFalse);
    expect(book.visible({'jain'}).any((recipe) => recipe.tags.contains('onion')), isFalse);
    expect(book.visible({'vegan'}).any((recipe) => recipe.tags.contains('meat') || recipe.tags.contains('dairy') || recipe.tags.contains('egg')), isFalse);
    final plan = const MealPlan(['', '', '', '', '', '', '']).withDay(0, book.recipes.first.id);
    final shop = ShoppingList.of(book, plan, gentle: true);
    expect(shop.lines, isNotEmpty);
    expect(shop.lines.join(' '), isNot(contains(RegExp(r'\d'))));
    expect(Settings.fromJson(const Settings(showNutrients: false, measureUnit: 'in', recipePlan: '["oats"]').toJson()).measureUnit, 'in');
    expect(Settings.fromJson(const Settings(recipePlan: '["oats"]').toJson()).recipePlan, '["oats"]');
    expect(const Settings().showNutrients, isTrue);
  });

  test('a gentle report has no digits and the PDF says it is not medical advice', () async {
    final gentle = ReportDraft.compose(days: 7, gentle: true, fasts: 3, meals: 4, checkIns: 2, weight: const [70, 69, 68]);
    expect(gentle.leaksDigits, isFalse);
    expect(gentle.sections, contains(ProgressReport.disclaimer));
    final plain = ReportDraft.compose(days: 14, gentle: false, fasts: 3, meals: 4, checkIns: 1, weight: const [70, 71]);
    expect(plain.fasts, '3 fasts');
    expect(plain.checkIns, '1 check-in');
    final bytes = await ReportPdf.bytes(gentle);
    final text = utf8.decode(bytes, allowMalformed: true);
    expect(text.startsWith('%PDF'), isTrue);
    expect(text.toLowerCase(), contains('medical'));
    expect(text.toLowerCase(), contains('advice'));
    expect(utf8.decode(await ReportPdf.bytes(gentle), allowMalformed: true), isNot(contains(RegExp(r'3 fasts'))));
  });

  test('schema 6 adds nutrient columns and measurements to a version 5 file', () async {
    final dir = await Directory.systemTemp.createTemp('snapfast-schema6');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/v5.sqlite');
    final raw = sqlite3.open(file.path);
    raw.execute('PRAGMA user_version = 5');
    raw.execute('''CREATE TABLE meal_rows (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      timestamp INTEGER NOT NULL,
      name TEXT NOT NULL,
      calories INTEGER NOT NULL,
      protein_g REAL NOT NULL,
      carbs_g REAL NOT NULL,
      fat_g REAL NOT NULL,
      photo_path TEXT,
      within_window INTEGER NOT NULL DEFAULT 1,
      source TEXT NOT NULL DEFAULT 'manual',
      items_json TEXT NOT NULL DEFAULT '',
      pinned INTEGER NOT NULL DEFAULT 0
    )''');
    raw.execute('''CREATE TABLE custom_food_rows (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      grams INTEGER NOT NULL,
      kcal INTEGER NOT NULL,
      protein_g REAL NOT NULL,
      carbs_g REAL NOT NULL,
      fat_g REAL NOT NULL
    )''');
    raw.execute("INSERT INTO meal_rows (timestamp, name, calories, protein_g, carbs_g, fat_g) VALUES (1, 'Rice', 200, 4, 40, 1)");
    raw.close();
    final db = SnapFastDb(NativeDatabase(file));
    addTearDown(db.close);
    final meal = (await db.allMeals()).single;
    expect(meal.fiberG, 0);
    expect(meal.sugarG, 0);
    expect(meal.sodiumMg, 0);
    await db.insertMeasure(2, 'waist', 80);
    expect((await db.allMeasures()).single.cm, 80);
    expect(db.schemaVersion, 7);
  });

  testWidgets('weight trend stays quiet and same-as-last is one tap', (tester) async {
    _unmount(tester);
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await db.insertWeight(DateTime(2026, 12, 1).millisecondsSinceEpoch, 70);
    await tester.pumpWidget(_host(db, ProgressScreen(now: DateTime(2026, 12, 4)), settings: const Settings(onboarded: true, healthAck: true, gentle: true)));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Weight'), 160, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Weight'));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const Key('weight-trend'))).data, isNot(contains(RegExp(r'\d'))));
    expect(tester.widget<Text>(find.byKey(const Key('weight-legend'))).data, isNot(contains(RegExp(r'\d'))));
    await tester.ensureVisible(find.byKey(const Key('weight-same')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('weight-same')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(await db.allWeights(), hasLength(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('recipes, measures, and the report stay inside 320 and 360 at text scale 1 and 2', (tester) async {
    _unmount(tester);
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await db.insertMeasure(1, 'waist', 80);
    for (final size in const [Size(320, 568), Size(360, 640)]) {
      await tester.binding.setSurfaceSize(size);
      for (final scale in const [1.0, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        final label = '${size.width.toInt()}x${size.height.toInt()} at ${scale}x';
        await tester.pumpWidget(_host(db, const RecipesPage(), settings: const Settings(onboarded: true, healthAck: true, gentle: true)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull, reason: 'Recipes $label');
        await tester.pumpWidget(_host(db, const MeasuresPage(), settings: const Settings(onboarded: true, healthAck: true, gentle: true)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull, reason: 'Measures $label');
        expect(find.text(MeasureCopy.lead), findsOneWidget);
        await tester.pumpWidget(_host(db, ReportPage(now: DateTime(2026, 12, 4)), settings: const Settings(onboarded: true, healthAck: true, gentle: true)));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Report $label');
        expect(find.text(ReportCopy.title), findsOneWidget);
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });
}

void _unmount(WidgetTester tester) {
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}

Widget _host(SnapFastDb db, Widget child, {Settings settings = const Settings(onboarded: true, healthAck: true)}) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
    ],
    child: MaterialApp(
      theme: ThemeData.dark(),
      home: KeyedSubtree(
        key: UniqueKey(),
        child: SnapPaletteScope(
          palette: SnapPalette.sage,
          child: SnapCanvas(
            dark: true,
            child: FTheme(data: SnapThemes.dark, child: child),
          ),
        ),
      ),
    ),
  );
}
