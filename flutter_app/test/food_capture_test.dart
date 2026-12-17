import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import 'package:snapfast/data/account.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/meal_photos.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/data/vision_client.dart';
import 'package:snapfast/domain/cuisine.dart';
import 'package:snapfast/domain/diet.dart';
import 'package:snapfast/domain/food_gate.dart';
import 'package:snapfast/domain/food_match.dart';
import 'package:snapfast/domain/local_plate.dart';
import 'package:snapfast/domain/surface_copy.dart';
import 'package:snapfast/domain/vision.dart';
import 'package:snapfast/features/persist.dart';
import 'package:snapfast/features/snap_screen.dart';
import 'package:snapfast/widgets/meal_editor.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/diet_palette.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory photos;
  late CuisineDb book;

  setUp(() async {
    photos = await Directory.systemTemp.createTemp('snapfast-meals');
    MealPhotos.debugDirectory = photos;
    final national = File('assets/dishes.json').readAsStringSync();
    final regional = File('assets/regional_dishes.json').readAsStringSync();
    final household = File('assets/household_dishes.json').readAsStringSync();
    book = CuisineDb.merge(CuisineDb.parse(national, regional), household);
  });

  tearDown(() async {
    MealPhotos.debugDirectory = null;
    if (photos.existsSync()) await photos.delete(recursive: true);
  });

  test('a saved photo is stored, and delete removes only that file', () async {
    final jpeg = _png(img.Image(width: 16, height: 16)..clear(img.ColorRgb8(20, 140, 60)));
    final path = await MealPhotos.save(jpeg);
    expect(File(path).existsSync(), isTrue);
    expect(MealPhotos.owned(path, photos), isTrue);
    expect(MealPhotos.owned('/tmp/meal.jpg', photos), isFalse);

    final outside = File('${photos.parent.path}/leave-me.jpg');
    await outside.writeAsBytes([1, 2, 3]);
    await MealPhotos.deleteIfOwned(outside.path);
    expect(outside.existsSync(), isTrue);
    await outside.delete();

    final db = SnapFastDb.memory();
    addTearDown(db.close);
    const estimate = MealEstimate(
      items: [MealItem(name: 'Roti / chapati', grams: 36, kcal: 73, p: 2.1, c: 12.8, f: 1.3)],
      confidence: 1,
      source: 'dish',
    );
    final id = await db.insertMeal(mealCompanion(estimate, timestamp: 1, withinWindow: true, photoPath: path));
    final row = (await db.allMeals()).single;
    expect(row.photoPath, path);

    await db.deleteMeal(id);
    expect(await db.allMeals(), isEmpty);
    expect(File(path).existsSync(), isFalse);
  });

  test('undo can keep the file, and a foreign path is never deleted', () async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final kept = await MealPhotos.save(_png(img.Image(width: 8, height: 8)..clear(img.ColorRgb8(10, 10, 10))));
    final foreignFile = File('${photos.parent.path}/snapfast-foreign.jpg');
    await foreignFile.writeAsBytes([9]);
    final foreign = await db.insertMeal(mealCompanion(
      const MealEstimate(items: [MealItem(name: 'Meal', grams: 1, kcal: 1, p: 0, c: 0, f: 0)], confidence: 1, source: 'manual'),
      timestamp: 2,
      withinWindow: true,
      photoPath: foreignFile.path,
    ));
    final owned = await db.insertMeal(mealCompanion(
      const MealEstimate(items: [MealItem(name: 'Dal', grams: 226, kcal: 143, p: 7, c: 15, f: 6)], confidence: 1, source: 'dish'),
      timestamp: 3,
      withinWindow: true,
      photoPath: kept,
    ));
    await db.deleteMeal(foreign);
    expect(foreignFile.existsSync(), isTrue);
    await foreignFile.delete();
    await db.deleteMeal(owned, keepPhoto: true);
    expect(File(kept).existsSync(), isTrue);
    await MealPhotos.deleteIfOwned(kept);
    expect(File(kept).existsSync(), isFalse);
  });

  test('anonymous sign-in waits for consent, and the sheet says so', () {
    expect(AccountService.shouldSignInAnonymously(allowAnonymous: false, hasUser: false), isFalse);
    expect(AccountService.shouldSignInAnonymously(allowAnonymous: true, hasUser: false), isTrue);
    expect(AccountService.shouldSignInAnonymously(allowAnonymous: true, hasUser: true), isFalse);
    expect(SurfaceCopy.consentBody, contains('anonymous id'));
    expect(SurfaceCopy.consentBody, contains('Grok'));
    expect(SurfaceCopy.consentBody, contains('nutrition proxy'));
    expect(SurfaceCopy.consentBody, contains('journal'));
  });

  test('a flat gray frame is held, and a pale textured frame is not', () {
    final gray = img.Image(width: 32, height: 32)..clear(img.ColorRgb8(140, 140, 140));
    expect(FoodGateCheck.assess(_png(gray)), FoodGate.unlikely);
    final rice = img.Image(width: 32, height: 32);
    for (var y = 0; y < 32; y++) {
      for (var x = 0; x < 32; x++) {
        final shade = 210 + ((x * 3 + y * 5) % 30);
        rice.setPixelRgb(x, y, shade, shade - 4, shade - 8);
      }
    }
    expect(FoodGateCheck.assess(_png(rice)), FoodGate.unsure);
    final tiny = img.Image(width: 1, height: 1)..setPixelRgb(0, 0, 140, 140, 140);
    expect(FoodGateCheck.assess(_png(tiny)), FoodGate.unsure);
  });

  test('a strong hint stays on the dish book and is labeled local', () {
    final local = LocalPlate.fromHint(book, 'roti');
    expect(local, isNotNull);
    expect(local!.source, 'dish');
    expect(local.items.single.name, 'Roti / chapati');
    expect(local.items.single.grams, HouseholdMeasures.rotiGrams);
    expect(MealOrigin.label('dish'), 'From your dishes');
    expect(MealOrigin.label('grok+db'), 'From your dishes');
    expect(MealOrigin.label('grok'), 'Estimated');
    expect(MealOrigin.label('manual'), isNull);
    expect(LocalPlate.fromHint(book, ''), isNull);
  });

  test('household portions use the cited roti, katori, and shared plate', () {
    final roti = PlatePortion.forMeal('Roti / chapati');
    expect(roti.map((portion) => portion.grams), [36, 72, 108, 0]);
    expect(roti.last.share, 0.5);
    final dal = PlatePortion.forMeal('Dal');
    expect(dal.first.grams, HouseholdMeasures.smallKatoriMl);
    expect(dal.first.label, 'Small katori');
    expect(HouseholdMeasures.caption, contains('Indian Nutrient Databank'));
    expect(HouseholdMeasures.caption, contains('155 ml'));
    final rice = book.dishes.where((dish) => dish.key == 'boiledrice').single;
    expect(rice.grams, 300);
    expect(rice.kcal, 352);
    final chapati = book.dishes.where((dish) => dish.key == 'roti').single;
    expect(chapati.grams, 36);
    expect(chapati.kcal, 73);
  });

  test('synonyms, diet, and the local catalog retrieval stay in range', () {
    final daal = FoodMatch.rank(book, 'daal', limit: 3);
    expect(daal.first.dish.english.toLowerCase(), contains('dal'));
    final veg = FoodMatch.rank(book, 'chicken', diet: DietKind.vegetarian, limit: 5);
    expect(veg.every((hit) => !hit.dish.tags.contains('meat')), isTrue);
    final report = FoodEval.run(book);
    expect(report.total, FoodEval.cases.length);
    expect(report.top3, greaterThan(0));
    // Catalog retrieval, not a photo-model score.
    // ignore: avoid_print
    print('food-eval top1 ${report.top1}/${report.total} top3 ${report.top3}/${report.total}');
    for (final row in report.rows) {
      // ignore: avoid_print
      print('food-eval ${row.query} top1=${row.top1} top3=${row.top3} ${row.names.join(", ")}');
    }
    expect(DietPalette.contrast(DietPalette.vegLight.accent, SnapTokens.canvasLight), greaterThanOrEqualTo(4.5));
    expect(DietPalette.contrast(DietPalette.vegDark.accent, SnapTokens.canvas), greaterThanOrEqualTo(4.5));
    expect(DietPalette.contrast(DietPalette.warmLight.accent, SnapTokens.canvasLight), greaterThanOrEqualTo(4.5));
    expect(DietPalette.contrast(DietPalette.warmDark.accent, SnapTokens.canvas), greaterThanOrEqualTo(4.5));
    expect(DietPalette.vegLight.accent, isNot(const Color(0xFFFF0000)));
  });

  test('saving a vision estimate stores the photo and spends one scan', () async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final container = ProviderContainer(overrides: [
      settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, visionConsent: true)),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
    ]);
    addTearDown(container.dispose);
    final jpeg = _colorful();
    const estimate = MealEstimate(
      items: [MealItem(name: 'Weekday plate', grams: 100, kcal: 180, p: 6, c: 20, f: 7)],
      confidence: 0.8,
      source: 'grok',
    );
    expect(ScanAccounting.countsTowardQuota(estimate), isTrue);
    expect(container.read(settingsProvider).scansToday, 0);
    await logMeal(
      db: db,
      settings: container.read(settingsProvider.notifier),
      edit: MealEdit(estimate: estimate, loggedAt: DateTime.now(), note: ''),
      withinWindow: true,
      photo: jpeg,
      spendScan: true,
    );
    expect(container.read(settingsProvider).scansToday, 1);
    final saved = (await db.allMeals()).single;
    expect(saved.photoPath, isNotNull);
    expect(File(saved.photoPath!).readAsBytesSync(), jpeg);
    await db.deleteMeal(saved.id);
    expect(File(saved.photoPath!).existsSync(), isFalse);

    await logMeal(
      db: db,
      settings: container.read(settingsProvider.notifier),
      edit: MealEdit(
        estimate: const MealEstimate(items: [MealItem(name: 'Dal', grams: 226, kcal: 143, p: 7, c: 15, f: 6)], confidence: 1, source: 'dish'),
        loggedAt: DateTime.now(),
        note: '',
      ),
      withinWindow: true,
      spendScan: false,
    );
    expect(container.read(settingsProvider).scansToday, 1);
  });

  testWidgets('closing the estimate does not spend a scan', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final httpClient = _FoodReply();
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final container = ProviderContainer(overrides: [
      settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true, visionConsent: true)),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(_snap(container, VisionClient(httpClient: httpClient), _colorful()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Add'), findsWidgets);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(container.read(settingsProvider).scansToday, 0);
    expect(await db.allMeals(), isEmpty);
    expect(httpClient.calls, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a flat photo is not uploaded', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final httpClient = _FoodReply();
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final container = ProviderContainer(overrides: [
      settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true, visionConsent: true)),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
    ]);
    addTearDown(container.dispose);
    final gray = img.Image(width: 48, height: 48)..clear(img.ColorRgb8(128, 128, 128));
    await tester.pumpWidget(_snap(container, VisionClient(httpClient: httpClient), _png(gray)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('food-gate')), findsOneWidget);
    expect(httpClient.calls, 0);
    expect(container.read(settingsProvider).scansToday, 0);
    await tester.pumpWidget(const SizedBox());
  });
}

Widget _snap(ProviderContainer container, VisionClient client, Uint8List jpeg) {
  return UncontrolledProviderScope(
    container: container,
    child: SnapCanvas(
      dark: false,
      child: FTheme(
        data: SnapThemes.light,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Navigator(
            onGenerateRoute: (settings) => PageRouteBuilder<void>(
              pageBuilder: (context, animation, secondary) => SnapScreen(client: client, initialJpeg: jpeg),
            ),
          ),
        ),
      ),
    ),
  );
}

Uint8List _png(img.Image image) => Uint8List.fromList(img.encodePng(image));

Uint8List _colorful() {
  final image = img.Image(width: 32, height: 32);
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      image.setPixelRgb(x, y, (x * 20) % 255, 80 + y, 40);
    }
  }
  return _png(image);
}

class _FoodReply extends http.BaseClient {
  int calls = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    calls++;
    final body = utf8.encode(jsonEncode({
      'is_food': true,
      'confidence': 0.8,
      'items': [
        {'name': 'Weekday plate', 'grams': 100, 'calories': 180, 'protein_g': 6, 'carbs_g': 20, 'fat_g': 7},
      ],
    }));
    return http.StreamedResponse(Stream<List<int>>.value(body), 200);
  }
}
