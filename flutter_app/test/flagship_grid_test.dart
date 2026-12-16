import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/vision.dart';
import 'package:snapfast/features/snap_screen.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/snap_motion.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/meal_editor.dart';

import 'visual_audit_test.dart';

/// Phone frames of the screens this branch restyles. Set SNAPFAST_GRID to a
/// directory to write one PNG per cell; the test still renders when unset.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(loadAuditFonts);
  setUp(() => SnapMotion.debugReduce = true);
  tearDown(() => SnapMotion.debugReduce = null);

  testWidgets('flagship screens render without a debug banner', (tester) async {
    final dir = Platform.environment['SNAPFAST_GRID'];
    final full = dir != null && dir.isNotEmpty;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cells = full
        ? [
            for (final palette in ['sage', 'rose', 'sand'])
              for (final dark in [false, true]) (palette: palette, dark: dark, gentle: false),
            (palette: 'sage', dark: false, gentle: true),
            (palette: 'sage', dark: true, gentle: true),
          ]
        : [(palette: 'rose', dark: false, gentle: false)];

    for (final cell in cells) {
      final stem = cell.gentle ? 'gentle-${cell.dark ? 'dark' : 'light'}' : '${cell.palette}-${cell.dark ? 'dark' : 'light'}';
      final now = DateTime.now();
      final db = SnapFastDb.memory();
      await _seed(db, now);
      final settings = Settings(
        onboarded: true,
        healthAck: true,
        haptics: false,
        theme: cell.dark ? 'dark' : 'light',
        palette: cell.palette,
        gentle: cell.gentle,
        premium: true,
        visionConsent: true,
        activeFastStartMs: now.subtract(const Duration(hours: 5)).millisecondsSinceEpoch,
      );
      await tester.pumpWidget(_app(settings, db));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      _settle(tester, 'today-$stem');
      expect(find.text('DEBUG'), findsNothing);
      await _shoot(tester, dir, 'today-$stem');

      for (final route in [
        ('/timer', 'timer', 'Timer'),
        ('/progress', 'progress', 'Progress'),
        ('/journal', 'journal', 'Journal'),
        ('/me', 'me', 'Me'),
        ('/me/pebbles', 'pebbles', 'Pebbles'),
      ]) {
        GoRouter.of(tester.element(find.byType(FScaffold).last)).go(route.$1);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        _settle(tester, '${route.$2}-$stem');
        expect(find.text(route.$3), findsWidgets, reason: '${route.$2}-$stem');
        await _shoot(tester, dir, '${route.$2}-$stem');
      }

      await tester.pumpWidget(_frame(
        dark: cell.dark,
        palette: cell.palette,
        gentle: cell.gentle,
        child: const SnapScreen(initialMessage: 'Oats and berries are ready to log.'),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      _settle(tester, 'snap-$stem');
      await _shoot(tester, dir, 'snap-$stem');

      final draft = MealDraft(
        estimate: const MealEstimate(
          items: [MealItem(name: 'Oats and berries', grams: 240, kcal: 420, p: 16, c: 58, f: 12)],
          confidence: 0.9,
          source: 'search',
        ),
      );
      await tester.pumpWidget(_frame(
        dark: cell.dark,
        palette: cell.palette,
        gentle: cell.gentle,
        child: MealEditor(draft: draft, gentle: cell.gentle, onSave: (_) {}),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      _settle(tester, 'meal-$stem');
      await _shoot(tester, dir, 'meal-$stem');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 200));
    }
  });
}

void _settle(WidgetTester tester, String name) {
  final error = tester.takeException();
  if (error != null && !error.toString().contains('GlobalKey') && !error.toString().contains('MissingPlugin')) {
    fail('$name: $error');
  }
}

Future<void> _seed(SnapFastDb db, DateTime now) async {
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
}

String _samplePhoto() {
  final picture = img.Image(width: 96, height: 96);
  img.fill(picture, color: img.ColorRgb8(232, 214, 186));
  img.fillCircle(picture, x: 48, y: 52, radius: 28, color: img.ColorRgb8(196, 122, 74));
  final file = File('${Directory.systemTemp.path}/snapfast-grid-oats.png');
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
    child: const RepaintBoundary(key: Key('grid-frame'), child: SnapFastApp()),
  );
}

Widget _frame({required bool dark, required String palette, required bool gentle, required Widget child}) {
  final tone = SnapPalettes.resolve(palette, dark: dark);
  final base = dark ? SnapThemes.dark : SnapThemes.light;
  final theme = FThemeData(
    touch: true,
    debugLabel: base.debugLabel,
    colors: base.colors.copyWith(primary: tone.fasting, primaryForeground: tone.ink),
    typography: base.typography,
  );
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      settingsSeedProvider.overrideWithValue(Settings(
        onboarded: true,
        healthAck: true,
        haptics: false,
        theme: dark ? 'dark' : 'light',
        palette: palette,
        gentle: gentle,
      )),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
    ],
    child: RepaintBoundary(
      key: const Key('grid-frame'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
        home: SnapPaletteScope(
          palette: tone,
          child: SnapCanvas(
            dark: dark,
            child: FTheme(
              data: theme,
              child: FScaffold(child: child),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _shoot(WidgetTester tester, String? dir, String name) async {
  if (dir == null || dir.isEmpty) return;
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('grid-frame')));
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1));
  if (image == null) return;
  final bytes = await tester.runAsync(() => image.toByteData(format: ui.ImageByteFormat.png));
  if (bytes == null) return;
  final file = File('$dir/$name.png');
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes.buffer.asUint8List());
}
