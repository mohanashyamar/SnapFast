import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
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

  testWidgets('main screens render at 390x844 in light and dark', (
    tester,
  ) async {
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

Future<void> _onboarding(
  WidgetTester tester, {
  required bool dark,
  required String? dir,
  required String tone,
}) async {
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

Future<void> _gallery(
  WidgetTester tester, {
  required bool dark,
  required String? dir,
  required String tone,
  required bool running,
}) async {
  final now = DateTime(2026, 12, 4, 18);
  final db = SnapFastDb.memory();
  await db.insertMeal(
    MealRowsCompanion.insert(
      timestamp: now.millisecondsSinceEpoch,
      name: 'Oats and berries',
      calories: 420,
      proteinG: 16,
      carbsG: 58,
      fatG: 12,
    ),
  );
  await db.insertFast(
    FastRowsCompanion.insert(
      startMs: now.subtract(const Duration(hours: 14)).millisecondsSinceEpoch,
      endMs: Value(
        now.subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
      ),
      targetHours: 16,
      protocolId: '16:8',
      feel: const Value('bright'),
    ),
  );
  await db.insertWater(now.millisecondsSinceEpoch, 500);
  await db.insertWeight(
    now.subtract(const Duration(days: 6)).millisecondsSinceEpoch,
    72,
  );
  await db.insertWeight(now.millisecondsSinceEpoch, 71.2);
  final settings = Settings(
    onboarded: true,
    healthAck: true,
    theme: dark ? 'dark' : 'light',
    premium: true,
    visionConsent: true,
    coachConsent: true,
    activeFastStartMs: running
        ? now.subtract(const Duration(hours: 5)).millisecondsSinceEpoch
        : 0,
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
    ]) {
      GoRouter.of(tester.element(find.byType(FScaffold).first)).go(route.$1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 160));
      final error = tester.takeException();
      if (error != null && !error.toString().contains('GlobalKey')) {
        fail('${route.$2}: $error');
      }
      await _shoot(tester, dir, '${route.$2}-$tone');
    }
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _still(
  WidgetTester tester, {
  required bool dark,
  required String? dir,
  required String tone,
}) async {
  final days = List.generate(
    7,
    (i) => DateTime(2026, 12, 4).subtract(Duration(days: 6 - i)),
  );
  final marks = [
    DayMark.good,
    DayMark.pause,
    DayMark.good,
    DayMark.good,
    DayMark.pause,
    DayMark.good,
    DayMark.good,
  ];
  await tester.pumpWidget(
    _frame(
      dark: dark,
      child: RhythmCard(marks: marks, days: days, gentle: false, faith: false),
    ),
  );
  await tester.pump();
  await _shoot(tester, dir, 'rhythm-$tone');

  await tester.pumpWidget(
    _frame(
      dark: dark,
      child: const SnapScreen(initialMessage: 'Oats and berries are ready to log.'),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
  expect(tester.takeException(), isNull, reason: 'snap');
  await _shoot(tester, dir, 'snap-$tone');

  final draft = MealDraft(
    estimate: const MealEstimate(
      items: [
        MealItem(
          name: 'Oats and berries',
          grams: 240,
          kcal: 420,
          p: 16,
          c: 58,
          f: 12,
        ),
      ],
      confidence: 0.9,
      source: 'search',
    ),
  );
  await tester.pumpWidget(
    _frame(
      dark: dark,
      child: MealEditor(draft: draft, gentle: false, onSave: (_) {}),
    ),
  );
  await tester.pump();
  expect(tester.takeException(), isNull, reason: 'meal');
  await _shoot(tester, dir, 'meal-detail-$tone');
  await _shoot(tester, dir, 'log-sheet-$tone');
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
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
      settingsSeedProvider.overrideWithValue(
        Settings(
          onboarded: true,
          healthAck: true,
          theme: dark ? 'dark' : 'light',
        ),
      ),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
    ],
    child: RepaintBoundary(
      key: const Key('audit-frame'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: dark ? Brightness.dark : Brightness.light,
          fontFamily: SnapType.bodyFace,
          fontFamilyFallback: SnapType.fallback,
        ),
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
  if (error != null && !error.toString().contains('GlobalKey')) {
    fail('$name: $error');
  }
  if (dir == null || dir.isEmpty) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('audit-frame')),
  );
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1));
  if (image == null) return;
  final bytes = await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.png),
  );
  if (bytes == null) return;
  final file = File('$dir/$name.png');
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes.buffer.asUint8List());
}
