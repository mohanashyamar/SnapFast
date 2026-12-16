import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/platform/health_sync.dart';
import 'package:snapfast/state/providers.dart';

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

  testWidgets('health consent and settings in light and dark', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _shot(tester, theme: 'light', gentle: false, name: 'health-settings-light', page: 'settings');
    await _shot(tester, theme: 'dark', gentle: false, name: 'health-settings-dark', page: 'settings');
    await _shot(tester, theme: 'light', gentle: false, name: 'health-consent-light', page: 'consent');
    await _shot(tester, theme: 'dark', gentle: false, name: 'health-consent-dark', page: 'consent');
    await _shot(tester, theme: 'dark', gentle: true, name: 'health-consent-gentle-dark', page: 'consent');
  });
}

Future<void> _shot(
  WidgetTester tester, {
  required String theme,
  required bool gentle,
  required String name,
  required String page,
}) async {
  final health = MemoryHealthGateway();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(Settings(onboarded: true, healthAck: true, theme: theme, gentle: gentle)),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(SnapFastDb.memory()),
      healthGatewayProvider.overrideWithValue(health),
    ],
    child: const SnapFastApp(),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Me'));
  await tester.pumpAndSettle();
  await _reveal(tester, find.text('Health & Wear OS'));
  await tester.tap(find.text('Health & Wear OS'));
  await tester.pumpAndSettle();
  if (page == 'consent') {
    await _reveal(tester, find.byKey(const Key('health-connect')));
    await tester.tap(find.byKey(const Key('health-connect')));
    await tester.pumpAndSettle();
    expect(find.text('Health sharing'), findsOneWidget);
    await _save(tester, find.byKey(const Key('health-shot')), name);
  } else {
    await _save(tester, find.byKey(const Key('health-settings-shot')), name);
  }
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
  for (final dir in ['/opt/cursor/artifacts', 'build/screenshots']) {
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
