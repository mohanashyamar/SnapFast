import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/vision.dart';
import 'package:snapfast/features/rhythm_card.dart';
import 'package:snapfast/features/snap_screen.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/meal_editor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    await loadAuditFonts();
  });

  testWidgets('main screens render at 390x844 in light and dark', (tester) async {
    final dir = Platform.environment['SNAPFAST_AUDIT_DIR'];
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final dark in [false, true]) {
      final tone = dark ? 'dark' : 'light';
      await _onboarding(tester, dark: dark, dir: dir, tone: tone);
      await _gallery(tester, dark: dark, dir: dir, tone: tone, running: true);
      await _gallery(tester, dark: dark, dir: dir, tone: tone, running: false);
      await _still(tester, dark: dark, dir: dir, tone: tone);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });
}

/// Loads bundled faces and the Lucide icon font. Styles that leave the family
/// unset use the test face named Ahem, so a real Roboto file is registered there.
Future<void> loadAuditFonts() async {
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final raw in manifest) {
    final family = (raw as Map)['family'] as String;
    final loader = FontLoader(family);
    for (final face in raw['fonts'] as List<dynamic>) {
      loader.addFont(rootBundle.load((face as Map)['asset'] as String));
    }
    await loader.load();
  }
  final roboto = File('/home/ubuntu/sdk/flutter/engine/src/flutter/txt/third_party/fonts/Roboto-Regular.ttf');
  if (roboto.existsSync()) {
    final data = ByteData.sublistView(roboto.readAsBytesSync());
    final loader = FontLoader('Ahem')..addFont(Future<ByteData>.value(data));
    await loader.load();
  }
}

Future<void> _onboarding(WidgetTester tester, {required bool dark, required String? dir, required String tone}) async {
  final settings = Settings(onboarded: false, theme: dark ? 'dark' : 'light');
  await tester.pumpWidget(_app(settings, SnapFastDb.memory()));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
  for (var step = 0; step < 6; step++) {
    await _shoot(tester, dir, 'onboarding-$step-$tone');
    if (find.byKey(const Key('ob-ack')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('ob-ack')));
      await tester.pump();
    }
    if (step < 5) {
      await tester.tap(find.byKey(const Key('ob-next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
    }
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _gallery(WidgetTester tester, {required bool dark, required String? dir, required String tone, required bool running}) async {
  final now = DateTime.now();
  final db = SnapFastDb.memory();
  final photo = _samplePhoto();
  await db.insertMeal(MealRowsCompanion.insert(
    timestamp: now.millisecondsSinceEpoch,
    name: 'Oats and berries',
    calories: 420,
    proteinG: 16,
    carbsG: 58,
    fatG: 12,
    photoPath: Value(photo),
  ));
  await db.insertFast(FastRowsCompanion.insert(
    startMs: now.subtract(const Duration(hours: 14)).millisecondsSinceEpoch,
    endMs: Value(now.subtract(const Duration(hours: 2)).millisecondsSinceEpoch),
    targetHours: 16,
    protocolId: '16:8',
    feel: const Value('bright'),
  ));
  await db.insertWater(now.millisecondsSinceEpoch, 500);
  await db.insertWeight(now.subtract(const Duration(days: 6)).millisecondsSinceEpoch, 72);
  await db.insertWeight(now.millisecondsSinceEpoch, 71.2);
  final settings = Settings(
    onboarded: true,
    healthAck: true,
    theme: dark ? 'dark' : 'light',
    premium: true,
    visionConsent: true,
    coachConsent: true,
    activeFastStartMs: running ? now.subtract(const Duration(hours: 5)).millisecondsSinceEpoch : 0,
  );
  await tester.pumpWidget(_app(settings, db));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
  final name = running ? 'today-running' : 'today-idle';
  await _shoot(tester, dir, '$name-$tone');
  if (!running) {
    for (final route in [
      ('/journal', 'journal'),
      ('/progress', 'progress'),
      ('/timer', 'timer'),
      ('/me', 'me'),
      ('/me/appearance', 'settings'),
      ('/me/fasting', 'fasting'),
      ('/me/lessons', 'lessons'),
      ('/me/program', 'program'),
      ('/me/coach', 'coach'),
      ('/me/recipes', 'recipes'),
      ('/me/pro', 'paywall'),
      ('/me/circles', 'circles'),
      ('/me/challenges', 'challenges'),
      ('/me/pebbles', 'pebbles'),
    ]) {
      GoRouter.of(tester.element(find.byType(FScaffold).first)).go(route.$1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 160));
      final error = tester.takeException();
      if (error != null && !error.toString().contains('GlobalKey')) fail('${route.$2}: $error');
      await _shoot(tester, dir, '${route.$2}-$tone');
    }
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _still(WidgetTester tester, {required bool dark, required String? dir, required String tone}) async {
  final days = List.generate(7, (i) => DateTime(2026, 12, 4).subtract(Duration(days: 6 - i)));
  final marks = [DayMark.good, DayMark.pause, DayMark.good, DayMark.good, DayMark.pause, DayMark.good, DayMark.good];
  await tester.pumpWidget(_frame(dark: dark, child: RhythmCard(marks: marks, days: days, gentle: false, faith: false)));
  await tester.pump();
  await _shoot(tester, dir, 'rhythm-$tone');

  await tester.pumpWidget(_frame(dark: dark, child: const SnapScreen(initialMessage: 'Oats and berries are ready to log.')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
  final snapError = tester.takeException();
  if (snapError != null && !snapError.toString().contains('GlobalKey')) fail('snap: $snapError');
  await _shoot(tester, dir, 'snap-$tone');

  final draft = MealDraft(
    estimate: const MealEstimate(items: [MealItem(name: 'Oats and berries', grams: 240, kcal: 420, p: 16, c: 58, f: 12)], confidence: 0.9, source: 'search'),
  );
  await tester.pumpWidget(_frame(dark: dark, child: MealEditor(draft: draft, gentle: false, onSave: (_) {})));
  await tester.pump();
  final mealError = tester.takeException();
  if (mealError != null && !mealError.toString().contains('GlobalKey')) fail('meal: $mealError');
  await _shoot(tester, dir, 'meal-detail-$tone');
  await _shoot(tester, dir, 'log-sheet-$tone');
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}

String _samplePhoto() {
  final picture = img.Image(width: 96, height: 96);
  img.fill(picture, color: img.ColorRgb8(232, 214, 186));
  img.fillCircle(picture, x: 48, y: 52, radius: 28, color: img.ColorRgb8(196, 122, 74));
  img.fillCircle(picture, x: 36, y: 40, radius: 8, color: img.ColorRgb8(90, 48, 36));
  final file = File('${Directory.systemTemp.path}/snapfast-audit-oats.png');
  file.writeAsBytesSync(img.encodePng(picture));
  return file.path;
}

Widget _app(Settings settings, SnapFastDb db) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
    ],
    child: const RepaintBoundary(key: Key('audit-frame'), child: SnapFastApp()),
  );
}

Widget _frame({required bool dark, required Widget child}) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      settingsSeedProvider.overrideWithValue(Settings(onboarded: true, healthAck: true, theme: dark ? 'dark' : 'light')),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
    ],
    child: RepaintBoundary(
      key: const Key('audit-frame'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
        home: SnapPaletteScope(
          palette: SnapPalette.sage,
          child: SnapCanvas(
            dark: dark,
            child: FTheme(
              data: dark ? SnapThemes.dark : SnapThemes.light,
              child: FScaffold(child: child),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _shoot(WidgetTester tester, String? dir, String name) async {
  final error = tester.takeException();
  if (error != null && !error.toString().contains('GlobalKey')) fail('$name: $error');
  if (dir == null || dir.isEmpty) return;
  // File images only finish their disk read while the test is in runAsync.
  // precacheImage waits on a frame, so it deadlocks inside runAsync.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 20));
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('audit-frame')));
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1));
  if (image == null) return;
  final bytes = await tester.runAsync(() => image.toByteData(format: ui.ImageByteFormat.png));
  if (bytes == null) return;
  final file = File('$dir/$name.png');
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes.buffer.asUint8List());
}
