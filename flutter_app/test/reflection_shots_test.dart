import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/day.dart';
import 'package:snapfast/domain/week_reflection.dart';
import 'package:snapfast/features/reflection_pages.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/snap_motion.dart';
import 'package:snapfast/theme/tokens.dart';

import 'visual_audit_test.dart';

/// Phone frames of the weekly reflection screens. Set SNAPFAST_SHOTS to a
/// directory to write PNGs; the test still renders when the variable is unset.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(loadAuditFonts);
  setUp(() => SnapMotion.debugReduce = true);

  testWidgets('reflection screens render in light and dark', (tester) async {
    final dir = Platform.environment['SNAPFAST_SHOTS'];
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final sunday = DateTime(2026, 12, 13, 19);
    final db = await _week(tester);
    final earlier = WeekReflectionBook.save(
      '',
      const WeekReflection(weekKey: '2026-11-30', good: 'Quiet', hard: 'Schedule', intention: 'More water', note: 'A short note.'),
    );

    for (final palette in ['sage', 'rose', 'sand']) {
      for (final dark in [false, true]) {
        final tone = dark ? 'dark' : 'light';
        final stem = palette == 'sage' ? tone : '$palette-$tone';
        final settings = Settings(onboarded: true, healthAck: true, restDays: const {20261211}, palette: palette, theme: tone);
        await _frame(tester, ReflectionPage(now: sunday), settings: settings, db: db, dark: dark, palette: palette);
        await _shoot(tester, dir, 'hub-$stem');
        await _clear(tester);

        await _frame(tester, ReflectionWritePage(now: sunday, weekKey: '2026-12-07'), settings: settings, db: db, dark: dark, palette: palette);
        await _shoot(tester, dir, 'write-$stem');
        await _clear(tester);

        if (palette != 'sage') continue;
        await _frame(
          tester,
          ReflectionPage(now: sunday),
          settings: Settings(onboarded: true, healthAck: true, restDays: const {20261211}, palette: palette, theme: tone, reflection: earlier),
          db: db,
          dark: dark,
          palette: palette,
        );
        final past = find.byKey(const Key('reflection-past-2026-11-30'));
        final list = find.descendant(of: find.byType(ReflectionPage), matching: find.byType(ListView));
        for (var i = 0; i < 10; i++) {
          if (tester.any(past)) {
            final top = tester.getTopLeft(past).dy;
            if (top >= 80 && top < 520) break;
          }
          await tester.drag(list, const Offset(0, -360));
          await tester.pump();
        }
        expect(past, findsOneWidget);
        await _shoot(tester, dir, 'history-$tone');
        await _clear(tester);
      }
    }

    await _frame(
      tester,
      ReflectionPage(now: sunday),
      settings: const Settings(onboarded: true, healthAck: true, restDays: {20261211}, gentle: true),
      db: db,
      dark: false,
      palette: 'sage',
    );
    expect(find.text('a few'), findsWidgets);
    expect(find.textContaining(RegExp(r'\d')), findsNothing);
    await _shoot(tester, dir, 'hub-gentle-light');
    await _clear(tester);
    if (dir != null && dir.isNotEmpty) _grid(dir);
  });
}

void _grid(String dir) {
  const names = ['hub-light.png', 'hub-rose-light.png', 'hub-sand-light.png', 'hub-dark.png', 'hub-rose-dark.png', 'hub-sand-dark.png'];
  const tileW = 360;
  const tileH = 720;
  final grid = img.Image(width: tileW * 3, height: tileH * 2);
  img.fill(grid, color: img.ColorRgb8(18, 20, 24));
  for (var i = 0; i < names.length; i++) {
    final tile = img.decodePng(File('$dir/${names[i]}').readAsBytesSync());
    if (tile == null) continue;
    img.compositeImage(grid, img.copyResize(tile, width: tileW, height: tileH), dstX: (i % 3) * tileW, dstY: (i ~/ 3) * tileH);
  }
  File('$dir/hub-grid.png').writeAsBytesSync(img.encodePng(grid));
}

Future<void> _clear(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}

Future<SnapFastDb> _week(WidgetTester tester) async {
  final db = SnapFastDb.memory();
  final monday = DateTime(2026, 12, 7, 13);
  final wednesday = DateTime(2026, 12, 9, 13);
  final fastStart = DateTime(2026, 12, 8, 20);
  await tester.runAsync(() async {
    await db.insertMeal(MealRowsCompanion.insert(
      timestamp: monday.millisecondsSinceEpoch,
      name: 'Oats',
      calories: 400,
      proteinG: 14,
      carbsG: 50,
      fatG: 10,
    ));
    await db.insertMeal(MealRowsCompanion.insert(
      timestamp: wednesday.millisecondsSinceEpoch,
      name: 'Soup',
      calories: 500,
      proteinG: 20,
      carbsG: 40,
      fatG: 16,
    ));
    await db.insertFast(FastRowsCompanion.insert(
      startMs: fastStart.millisecondsSinceEpoch,
      endMs: Value(fastStart.add(const Duration(hours: 16)).millisecondsSinceEpoch),
      targetHours: 16,
      protocolId: '16:8',
    ));
    await db.insertWater(monday.millisecondsSinceEpoch, 800);
  });
  expect(DayKey.of(DateTime(2026, 12, 11)), 20261211);
  return db;
}

Future<void> _frame(
  WidgetTester tester,
  Widget child, {
  required Settings settings,
  required SnapFastDb db,
  required bool dark,
  required String palette,
}) async {
  final tone = SnapPalettes.resolve(palette, dark: dark);
  await tester.pumpWidget(ProviderScope(
    key: UniqueKey(),
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
    ],
    child: RepaintBoundary(
      key: const Key('reflection-shot'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? ThemeData.dark() : ThemeData.light(),
        home: SnapPaletteScope(
          palette: tone,
          child: SnapCanvas(
            dark: dark,
            child: FTheme(data: dark ? SnapThemes.dark : SnapThemes.light, child: child),
          ),
        ),
      ),
    ),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
}

Future<void> _shoot(WidgetTester tester, String? dir, String name) async {
  final error = tester.takeException();
  if (error != null) fail('$name: $error');
  if (dir == null || dir.isEmpty) return;
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('reflection-shot')));
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 3));
  if (image == null) return;
  final bytes = await tester.runAsync(() => image.toByteData(format: ui.ImageByteFormat.png));
  if (bytes == null) return;
  final file = File('$dir/$name.png');
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes.buffer.asUint8List());
}
