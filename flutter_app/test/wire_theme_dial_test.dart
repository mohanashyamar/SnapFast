import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:drift/drift.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/rhythm.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/snap_motion.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/stage_dial.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('theme, palette, and dial finish survive a settings round trip', () {
    final saved = const Settings(theme: 'light', palette: 'rose', dialFinish: 'ember', materialYou: false).toJson();
    final loaded = Settings.fromJson(saved);
    expect(loaded.theme, 'light');
    expect(loaded.palette, 'rose');
    expect(loaded.dialFinish, 'ember');
    expect(loaded.materialYou, isFalse);
    expect(DialFinish.of(loaded.dialFinish).bead, isNot(DialFinish.obsidian.bead));
    expect(DialFinish.of(loaded.dialFinish).track, isNot(DialFinish.obsidian.track));
  });

  testWidgets('a dial finish changes the bead on the ring', (tester) async {
    final obsidian = await _bead(tester, DialFinish.obsidian);
    final ember = await _bead(tester, DialFinish.ember);
    expect(ember, isNot(obsidian));
  });

  testWidgets('system theme follows a light platform', (tester) async {
    await _systemTheme(tester, Brightness.light, false);
  }, timeout: const Timeout(Duration(seconds: 20)));

  testWidgets('system theme follows a dark platform', (tester) async {
    await _systemTheme(tester, Brightness.dark, true);
  }, timeout: const Timeout(Duration(seconds: 20)));

  testWidgets('light, rose, and ember apply at once and come back after a restart', (tester) async {
    SnapMotion.debugReduce = true;
    addTearDown(() => SnapMotion.debugReduce = null);
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = MemorySettingsStore();
    final db = SnapFastDb.memory();
    addTearDown(db.close);

    Widget app(Settings seed) {
      return ProviderScope(
        overrides: [
          settingsSeedProvider.overrideWithValue(seed),
          settingsStoreProvider.overrideWithValue(store),
          dbProvider.overrideWithValue(db),
        ],
        child: const SnapFastApp(),
      );
    }

    await tester.pumpWidget(app(const Settings(onboarded: true, healthAck: true, haptics: false)));
    await _frames(tester);
    expect(SnapCanvas.darkOf(tester.element(find.byType(FScaffold).first)), isTrue);
    expect(find.byKey(const Key('today-dial-obsidian')), findsOneWidget);

    await tester.tap(find.text('Me'));
    await _frames(tester);
    GoRouter.of(tester.element(find.byType(FScaffold).first)).go('/me/appearance');
    await _frames(tester);

    await tester.tap(find.byKey(const Key('theme-light')));
    await _frames(tester);
    final appearance = tester.element(find.byKey(const Key('theme-segment')));
    expect(SnapCanvas.darkOf(appearance), isFalse);
    expect(SnapColors.of(appearance).canvas, SnapTokens.canvasLight);
    expect(store.saved?.theme, 'light');

    await tester.tap(find.byKey(const Key('palette-rose')));
    await _frames(tester);
    expect(SnapPalette.of(appearance).fasting, SnapPalettes.resolve('rose', dark: false).fasting);
    expect(store.saved?.palette, 'rose');
    expect(store.saved?.materialYou, isFalse);

    await tester.tap(find.byKey(const Key('theme-dark')));
    await _frames(tester);
    expect(SnapCanvas.darkOf(tester.element(find.byKey(const Key('theme-segment')))), isTrue);
    expect(store.saved?.theme, 'dark');
    await tester.tap(find.byKey(const Key('theme-light')));
    await _frames(tester);

    final ember = find.byKey(const Key('finish-ember'));
    expect(ember.hitTestable(), findsOneWidget);
    await tester.tap(ember);
    await _frames(tester);
    expect(store.saved?.dialFinish, 'ember');
    expect(find.text('Using'), findsWidgets);

    await _unmount(tester);
    await tester.pumpWidget(app(store.saved!));
    await _frames(tester);
    final home = tester.element(find.byType(FScaffold).first);
    expect(SnapCanvas.darkOf(home), isFalse);
    expect(SnapColors.of(home).canvas, SnapTokens.canvasLight);
    expect(SnapPalette.of(home).id, 'rose');
    expect(find.byKey(const Key('today-dial-ember')), findsOneWidget);
    expect(find.byKey(const Key('today-dial-obsidian')), findsNothing);
    await _unmount(tester);
  });
}

Future<void> _systemTheme(WidgetTester tester, Brightness platform, bool dark) async {
  SnapMotion.debugReduce = true;
  addTearDown(() => SnapMotion.debugReduce = null);
  final store = MemorySettingsStore();
  final db = SnapFastDb.memory();
  addTearDown(db.close);
  tester.platformDispatcher.platformBrightnessTestValue = platform;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(const Settings(onboarded: true, healthAck: true, haptics: false, theme: 'system')),
      settingsStoreProvider.overrideWithValue(store),
      dbProvider.overrideWithValue(db),
    ],
    child: const SnapFastApp(),
  ));
  await _frames(tester);
  expect(SnapCanvas.darkOf(tester.element(find.byType(FScaffold).first)), dark);
  await _unmount(tester);
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 50));
}

void _quiet() {}

Future<void> _frames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

Future<int> _bead(WidgetTester tester, DialFinish finish) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: SnapCanvas(
        dark: true,
        child: FTheme(
          data: SnapThemes.dark,
          child: SnapPaletteScope(
            palette: SnapPalettes.resolve('sage', dark: true),
            child: Center(
              child: StageDial(
                hours: 8,
                stages: const [Stage.fed, Stage.early],
                finish: finish,
                headline: '',
                center: '',
                onTap: _quiet,
                size: 120,
                arc: const Color(0xFF9FD3BE),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
  final image = await tester.runAsync(boundary.toImage);
  final bytes = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.rawRgba));
  const sweep = (8 / 12) * math.pi * 2;
  final angle = -math.pi / 2 + sweep;
  const radius = 120 / 2 - 18;
  final x = (60 + math.cos(angle) * radius).round().clamp(0, 119);
  final y = (60 + math.sin(angle) * radius).round().clamp(0, 119);
  final pixel = (y * image!.width + x) * 4;
  final data = bytes!;
  return (data.getUint8(pixel) << 16) | (data.getUint8(pixel + 1) << 8) | data.getUint8(pixel + 2);
}
