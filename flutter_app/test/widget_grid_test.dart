import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/widget_board.dart';
import 'package:snapfast/features/home_controls_page.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/home_widget_card.dart';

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
    final roboto = File('/home/ubuntu/flutter/engine/src/flutter/txt/third_party/fonts/Roboto-Regular.ttf');
    if (roboto.existsSync()) {
      ByteData bytes() => ByteData.sublistView(roboto.readAsBytesSync());
      final ahem = FontLoader('Ahem')..addFont(Future<ByteData>.value(bytes()));
      await ahem.load();
      final named = FontLoader('Roboto')..addFont(Future<ByteData>.value(bytes()));
      await named.load();
    }
  });

  testWidgets('widget cards follow the palette and keep missed slate', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final rose = SnapPalettes.resolve('rose', dark: false);
    await _cards(tester, dark: false, palette: rose, child: _matrix(dark: false));
    final rosePng = await _png(tester);
    expect(_near(rosePng, 0xFF8E4A5C, 24), isTrue, reason: 'rose action');
    expect(_near(rosePng, 0xFF1FBF86, 18), isFalse, reason: 'sage bleed');
    expect(_near(rosePng, 0xFF3F6F5E, 18), isFalse, reason: 'sage bleed');
    expect(_near(rosePng, 0xFFE15D64, 28), isFalse, reason: 'red');
    expect(_near(rosePng, 0xFF6B7785, 12), isTrue, reason: 'slate');

    final sand = SnapPalettes.resolve('sand', dark: true);
    await _cards(tester, dark: true, palette: sand, child: _matrix(dark: true));
    final sandPng = await _png(tester);
    expect(_near(sandPng, 0xFFE6C7A2, 24), isTrue, reason: 'sand action');
    expect(_near(sandPng, 0xFF9FD3BE, 18), isFalse, reason: 'sage bleed');
    expect(_near(sandPng, 0xFFE15D64, 28), isFalse, reason: 'red');

    for (final box in tester.widgetList<DecoratedBox>(find.descendant(of: find.byType(HomeWidgetCard), matching: find.byType(DecoratedBox)))) {
      final decoration = box.decoration;
      if (decoration is BoxDecoration) {
        expect(decoration.boxShadow ?? const <BoxShadow>[], isEmpty);
      }
    }
    expect(find.text('Start −30 m'), findsNothing);
    expect(find.textContaining(RegExp(r'\b(ramadan|mosque|prayer|ketosis)\b')), findsNothing);

    final dir = Platform.environment['SNAPFAST_GRID'];
    if (dir != null && dir.isNotEmpty) await _writeGrid(tester, dir);
    await tester.pumpWidget(const SizedBox());
  });
}

Widget _matrix({required bool dark}) {
  final rows = <Widget>[];
  for (final row in _states()) {
    rows.add(Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(row.$1, style: SnapType.caption.copyWith(color: dark ? SnapTokens.label : SnapTokens.labelLight)),
    ));
    rows.add(Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 200, child: HomeWidgetCard(face: row.$2, wide: false, dark: dark)),
          const SizedBox(width: 12),
          SizedBox(width: 300, child: HomeWidgetCard(face: row.$2, wide: true, dark: dark)),
        ],
      ),
    ));
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
}

List<(String, WidgetFace)> _states() {
  WidgetFace board({
    required bool gentle,
    bool missed = false,
    bool locked = false,
    DateTime? at,
    FastingInput input = const FastingInput(),
  }) {
    final clock = at ?? DateTime(2026, 12, 4, 15);
    final status = FastingEngine.status(input, clock);
    final elapsed = FastingEngine.elapsedHours(status, clock);
    final stage = FastingEngine.stageAt(status.inEatingWindow || status.fastingOff ? 0 : elapsed);
    return WidgetBoard.compose(now: clock, status: status, stage: stage, gentle: gentle, missed: missed, locked: locked);
  }

  final noon = DateTime(2026, 12, 4, 15);
  return [
    ('No fast', board(gentle: false, at: DateTime(2026, 12, 4, 22))),
    ('Fasting', board(gentle: false, input: FastingInput(activeFastStartMs: noon.subtract(const Duration(hours: 6)).millisecondsSinceEpoch))),
    ('Eating window', board(gentle: false, at: DateTime(2026, 12, 4, 13))),
    ('Gentle', board(gentle: true, input: FastingInput(activeFastStartMs: noon.subtract(const Duration(hours: 20)).millisecondsSinceEpoch))),
    ('Faith', board(gentle: false, input: FastingInput(activeFastStartMs: noon.subtract(const Duration(hours: 13)).millisecondsSinceEpoch))),
    ('Missed', board(gentle: false, missed: true, input: FastingInput(activeFastStartMs: noon.subtract(const Duration(hours: 2)).millisecondsSinceEpoch))),
    ('Locked', board(gentle: false, locked: true)),
  ];
}

Future<void> _writeGrid(WidgetTester tester, String dir) async {
  Directory(dir).createSync(recursive: true);
  const palettes = ['sage', 'rose', 'sand'];
  final tiles = <img.Image>[];
  for (final dark in [false, true]) {
    for (final id in palettes) {
      final palette = SnapPalettes.resolve(id, dark: dark);
      final tone = dark ? 'Dark' : 'Light';
      await _cards(
        tester,
        dark: dark,
        palette: palette,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$tone · ${palette.label}', style: SnapType.sectionTitle.copyWith(color: dark ? SnapTokens.text : SnapTokens.textLight)),
            const SizedBox(height: 8),
            _matrix(dark: dark),
          ],
        ),
      );
      final widgets = img.decodePng((await _png(tester)).buffer.asUint8List())!;
      await _settings(tester, dark: dark, palette: palette, id: id);
      final settings = img.decodePng((await _png(tester)).buffer.asUint8List())!;
      final width = widgets.width > settings.width ? widgets.width : settings.width;
      final tile = img.Image(width: width, height: widgets.height + settings.height + 16);
      img.fill(tile, color: img.ColorRgb8(10, 13, 16));
      img.compositeImage(tile, widgets, dstX: 0, dstY: 0);
      img.compositeImage(tile, settings, dstX: 0, dstY: widgets.height + 16);
      tiles.add(tile);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 40));
    }
  }
  final tileW = tiles.map((tile) => tile.width).reduce((a, b) => a > b ? a : b);
  final tileH = tiles.map((tile) => tile.height).reduce((a, b) => a > b ? a : b);
  final grid = img.Image(width: tileW * 3 + 32, height: tileH * 2 + 24);
  img.fill(grid, color: img.ColorRgb8(10, 13, 16));
  for (var i = 0; i < tiles.length; i++) {
    img.compositeImage(grid, tiles[i], dstX: 8 + (i % 3) * tileW, dstY: 8 + (i ~/ 3) * tileH);
  }
  File('$dir/grid.png').writeAsBytesSync(img.encodePng(grid));
}

Future<void> _cards(WidgetTester tester, {required bool dark, required SnapPalette palette, required Widget child}) async {
  tester.view.physicalSize = const Size(560, 1400);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(RepaintBoundary(
    key: const Key('grid-frame'),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: SnapCanvas(
        dark: dark,
        child: SnapPaletteScope(
          palette: palette,
          child: ColoredBox(
            color: dark ? SnapTokens.canvas : SnapTokens.canvasLight,
            child: Padding(padding: const EdgeInsets.all(12), child: child),
          ),
        ),
      ),
    ),
  ));
  await tester.pump();
}

Future<void> _settings(WidgetTester tester, {required bool dark, required SnapPalette palette, required String id}) async {
  tester.view.physicalSize = const Size(390, 1200);
  tester.view.devicePixelRatio = 1;
  final base = dark ? SnapThemes.dark : SnapThemes.light;
  final data = FThemeData(
    touch: true,
    debugLabel: base.debugLabel,
    colors: base.colors.copyWith(primary: palette.fasting, primaryForeground: palette.ink),
    typography: base.typography,
  );
  final db = SnapFastDb.memory();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(Settings(onboarded: true, healthAck: true, theme: dark ? 'dark' : 'light', palette: id, remindersOn: true, quietHoursOn: true)),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
    ],
    child: RepaintBoundary(
      key: const Key('grid-frame'),
      child: SnapPaletteScope(
        palette: palette,
        child: SnapCanvas(
          dark: dark,
          child: FTheme(
            data: data,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                brightness: dark ? Brightness.dark : Brightness.light,
                fontFamily: SnapType.bodyFace,
                fontFamilyFallback: SnapType.fallback,
              ),
              home: const HomeControlsPage(),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  final error = tester.takeException();
  if (error != null) fail('$id settings: $error');
}

Future<ByteData> _png(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('grid-frame')));
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1));
  final bytes = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
  if (bytes == null) fail('no pixels');
  return bytes;
}

bool _near(ByteData bytes, int argb, int tolerance) {
  final decoded = img.decodePng(bytes.buffer.asUint8List());
  if (decoded == null) return false;
  final wantR = (argb >> 16) & 255;
  final wantG = (argb >> 8) & 255;
  final wantB = argb & 255;
  for (var y = 0; y < decoded.height; y += 2) {
    for (var x = 0; x < decoded.width; x += 2) {
      final pixel = decoded.getPixel(x, y);
      if ((pixel.r - wantR).abs() <= tolerance && (pixel.g - wantG).abs() <= tolerance && (pixel.b - wantB).abs() <= tolerance) {
        return true;
      }
    }
  }
  return false;
}
