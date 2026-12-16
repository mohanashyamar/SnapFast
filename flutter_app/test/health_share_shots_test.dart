import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/platform/health_sync.dart';
import 'package:snapfast/state/providers.dart';

const _dirs = [
  '/opt/cursor/artifacts',
  '/cursor/stores/self',
  '/agent/repos/SnapFast/docs/screenshots',
];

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

  for (final palette in const ['sage', 'rose', 'sand']) {
    testWidgets('health shots $palette', (tester) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _session(tester, palette: palette, theme: 'light', gentle: false);
      await _session(tester, palette: palette, theme: 'dark', gentle: false);
      await _session(tester, palette: palette, theme: 'dark', gentle: true);
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  test('health shot grid', () {
    const names = [
      ['health-consent-sage-light', 'health-consent-rose-light', 'health-consent-sand-light'],
      ['health-consent-sage-dark', 'health-consent-rose-dark', 'health-consent-sand-dark'],
      ['health-consent-sage-gentle-dark', 'health-consent-rose-gentle-dark', 'health-consent-sand-gentle-dark'],
    ];
    const cellW = 280;
    const gap = 16;
    final rows = [
      for (final row in names)
        [
          for (final name in row) img.copyResize(img.decodePng(File('${_dirs.first}/$name.png').readAsBytesSync())!, width: cellW),
        ],
    ];
    final heights = [for (final row in rows) row.map((cell) => cell.height).reduce((a, b) => a > b ? a : b)];
    final totalH = heights.fold<int>(gap, (sum, height) => sum + height + gap);
    const totalW = cellW * 3 + gap * 4;
    final canvas = img.Image(width: totalW, height: totalH);
    img.fill(canvas, color: img.ColorRgb8(18, 22, 28));
    var y = gap;
    for (var r = 0; r < rows.length; r++) {
      var x = gap;
      for (final cell in rows[r]) {
        img.compositeImage(canvas, cell, dstX: x, dstY: y);
        x += cellW + gap;
      }
      y += heights[r] + gap;
    }
    final bytes = img.encodePng(canvas);
    for (final dir in _dirs) {
      final file = File('$dir/health-grid.png');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes);
    }
    expect(File('${_dirs.first}/health-grid.png').lengthSync(), greaterThan(1000));
  });
}

Future<void> _session(WidgetTester tester, {required String palette, required String theme, required bool gentle}) async {
  final label = gentle ? 'gentle-dark' : theme;
  await tester.pumpWidget(ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(Settings(onboarded: true, healthAck: true, theme: theme, gentle: gentle, palette: palette)),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
      healthGatewayProvider.overrideWithValue(MemoryHealthGateway()),
    ],
    child: const SnapFastApp(),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Me'));
  await tester.pumpAndSettle();
  await _reveal(tester, find.text('Health & Wear OS'));
  await tester.tap(find.text('Health & Wear OS'));
  await tester.pumpAndSettle();
  await _save(tester, find.byKey(const Key('health-settings-shot')), 'health-settings-$palette-$label');
  await _reveal(tester, find.byKey(const Key('health-connect')));
  await tester.tap(find.byKey(const Key('health-connect')));
  await tester.pumpAndSettle();
  expect(find.text('Health sharing'), findsOneWidget);
  await _save(tester, find.byKey(const Key('health-shot')), 'health-consent-$palette-$label');
  await _reveal(tester, find.byKey(const Key('health-share-confirm')));
  await tester.tap(find.byKey(const Key('health-share-confirm')));
  await tester.pumpAndSettle();
  await _save(tester, find.byKey(const Key('health-settings-shot')), 'health-settings-on-$palette-$label');
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _save(WidgetTester tester, Finder target, String name) async {
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(target);
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 2));
  if (image == null) return;
  final bytes = await tester.runAsync(() => image.toByteData(format: ui.ImageByteFormat.png));
  if (bytes == null) return;
  final data = bytes.buffer.asUint8List();
  for (final dir in _dirs) {
    final file = File('$dir/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data);
  }
}

Future<void> _reveal(WidgetTester tester, Finder target) async {
  for (final delta in const [0.0, -280.0, -280.0, -280.0, -280.0, 1120.0, -280.0, -280.0]) {
    if (target.hitTestable().evaluate().isNotEmpty) return;
    if (delta == 0) continue;
    final scrollables = find.byWidgetPredicate((widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down);
    final visible = scrollables.hitTestable();
    final handle = visible.evaluate().isNotEmpty ? visible : scrollables;
    if (handle.evaluate().isEmpty) break;
    await tester.drag(handle.last, Offset(0, delta));
    await tester.pumpAndSettle();
  }
  expect(target.hitTestable(), findsOneWidget);
}
