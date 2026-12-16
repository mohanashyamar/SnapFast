import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

    for (final dark in [false, true]) {
      final tone = dark ? 'dark' : 'light';
      await _frame(
        tester,
        ReflectionPage(now: sunday),
        settings: const Settings(onboarded: true, healthAck: true, restDays: {20261211}),
        db: db,
        dark: dark,
      );
      await _shoot(tester, dir, 'hub-$tone');
      await _clear(tester);

      await _frame(
        tester,
        ReflectionWritePage(now: sunday, weekKey: '2026-12-07'),
        settings: const Settings(onboarded: true, healthAck: true, restDays: {20261211}),
        db: db,
        dark: dark,
      );
      await _shoot(tester, dir, 'write-$tone');
      await _clear(tester);

      await _frame(
        tester,
        ReflectionPage(now: sunday),
        settings: Settings(onboarded: true, healthAck: true, restDays: const {20261211}, reflection: earlier),
        db: db,
        dark: dark,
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
  });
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
}) async {
  final tone = SnapPalettes.resolve('sage', dark: dark);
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
