import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/features/fasting_calendar_page.dart';
import 'package:snapfast/state/providers.dart';
import 'package:image/image.dart' as img;

import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';

/// Light and dark stills of the shorter first run, the anchor window, and the
/// plain calendar. Writes PNGs only when SNAPFAST_AUDIT_DIR is set.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
    for (final raw in manifest) {
      final family = (raw as Map)['family'] as String;
      final loader = FontLoader(family);
      for (final face in raw['fonts'] as List<dynamic>) {
        loader.addFont(rootBundle.load((face as Map)['asset'] as String));
      }
      await loader.load();
    }
  });

  testWidgets('onboarding, anchor window, and calendar render in light and dark', (tester) async {
    final dir = Platform.environment['SNAPFAST_AUDIT_DIR'];
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final gentle in [false, true]) {
      for (final palette in const ['sage', 'rose', 'sand']) {
        for (final dark in [false, true]) {
          final tone = '${gentle ? 'gentle-' : ''}$palette-${dark ? 'dark' : 'light'}';
          await _onboarding(tester, dark: dark, palette: palette, gentle: gentle, dir: dir, tone: tone);
          await _window(tester, dark: dark, palette: palette, gentle: gentle, dir: dir, tone: tone);
          await _calendar(tester, dark: dark, palette: palette, gentle: gentle, dir: dir, tone: tone);
        }
      }
    }
    if (dir != null && dir.isNotEmpty) _grid(dir);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
  });
}

Future<void> _onboarding(WidgetTester tester, {required bool dark, required String palette, required bool gentle, required String? dir, required String tone}) async {
  await tester.pumpWidget(_app(Settings(onboarded: false, theme: dark ? 'dark' : 'light', palette: palette, gentle: gentle), SnapFastDb.memory()));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
  expect(find.text('Welcome'), findsWidgets);
  await _shoot(tester, dir, 'onboarding-welcome-$tone');

  await tester.tap(find.byKey(const Key('ob-next')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
  expect(find.text('Your modes'), findsOneWidget);
  await _shoot(tester, dir, 'onboarding-modes-$tone');

  await tester.tap(find.byKey(const Key('ob-skip')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
  expect(find.text('Health acknowledgement'), findsOneWidget);
  await _shoot(tester, dir, 'onboarding-acknowledgement-$tone');

  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _window(WidgetTester tester, {required bool dark, required String palette, required bool gentle, required String? dir, required String tone}) async {
  final settings = Settings(
    onboarded: true,
    healthAck: true,
    theme: dark ? 'dark' : 'light',
    palette: palette,
    gentle: gentle,
    anchorMeal: 'dinner',
    anchorMinute: 20 * 60,
    protocolId: '16:8',
  );
  await tester.pumpWidget(_app(settings, SnapFastDb.memory()));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
  GoRouter.of(tester.element(find.byType(FScaffold).first)).go('/me/fasting');
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  final scrollable = find.byType(Scrollable).last;
  await tester.scrollUntilVisible(find.byKey(const Key('window-timeline')), 160, scrollable: scrollable);
  await tester.pump();
  expect(find.text(gentle ? 'The evening meal closes the window.' : 'Dinner closes the window at 20:00.'), findsOneWidget);
  if (gentle) expect(find.textContaining('20:00'), findsNothing);
  expect(find.text('DEBUG'), findsNothing);
  await _shoot(tester, dir, 'window-$tone');
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _calendar(WidgetTester tester, {required bool dark, required String palette, required bool gentle, required String? dir, required String tone}) async {
  final settings = Settings(
    onboarded: true,
    healthAck: true,
    theme: dark ? 'dark' : 'light',
    palette: palette,
    gentle: gentle,
    observances: const {'nine-night'},
  );
  await tester.pumpWidget(_page(
    settings,
    FastingCalendarPage(now: DateTime(2026, 3, 19)),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
  expect(find.textContaining('A fasting pattern is on today'), findsOneWidget);
  expect(find.textContaining('navratri'), findsNothing);
  await _shoot(tester, dir, 'calendar-$tone');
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

Widget _page(Settings settings, Widget child) {
  final dark = settings.theme == 'dark';
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
    ],
    child: RepaintBoundary(
      key: const Key('audit-frame'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
        home: SnapPaletteScope(
          palette: SnapPalettes.resolve(settings.palette, dark: dark),
          child: SnapCanvas(
            dark: dark,
            child: FTheme(
              data: dark ? SnapThemes.dark : SnapThemes.light,
              child: child,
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

void _grid(String dir) {
  const screens = ['onboarding-welcome', 'onboarding-modes', 'onboarding-acknowledgement', 'window', 'calendar'];
  const moods = ['', 'gentle-'];
  const palettes = ['sage', 'rose', 'sand'];
  const themes = ['light', 'dark'];
  const cellWidth = 180;
  final sample = img.decodePng(File('$dir/onboarding-welcome-sage-light.png').readAsBytesSync());
  if (sample == null) return;
  final cellHeight = (sample.height * cellWidth / sample.width).round();
  final sheet = img.Image(width: cellWidth * palettes.length * themes.length, height: cellHeight * screens.length * moods.length);
  var row = 0;
  for (final screen in screens) {
    for (final mood in moods) {
      var column = 0;
      for (final palette in palettes) {
        for (final theme in themes) {
          final shot = img.decodePng(File('$dir/$screen-$mood$palette-$theme.png').readAsBytesSync());
          if (shot == null) continue;
          final scaled = img.copyResize(shot, width: cellWidth, height: cellHeight);
          img.compositeImage(sheet, scaled, dstX: column * cellWidth, dstY: row * cellHeight);
          column++;
        }
      }
      row++;
    }
  }
  File('$dir/grid.png').writeAsBytesSync(img.encodePng(sheet));
}
