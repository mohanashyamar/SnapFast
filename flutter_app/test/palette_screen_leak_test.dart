import 'dart:math' as math;
import 'dart:typed_data';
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
import 'package:snapfast/features/snap_screen.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/snap_motion.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/chrome.dart';
import 'package:snapfast/widgets/pebble_badge.dart';
import 'package:snapfast/widgets/snap_scene.dart';

/// Rose and Sand, light and dark, on Progress, Pebbles, and Me.
/// The painted frames and the themed widgets on those screens must not use a Sage token.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  const sage = <Color>[
    SnapTokens.fasting,
    SnapTokens.fastingLight,
    SnapTokens.meal,
    SnapTokens.mealLight,
    Color(0xFF9FD3BE),
    Color(0xFF7EC8E3),
    Color(0xFF3F6F5E),
    Color(0xFF0C6E93),
  ];
  const purple = <Color>[SnapTokens.brandPurple, SnapTokens.brandPurpleLight];

  setUp(() => SnapMotion.debugReduce = true);
  tearDown(() => SnapMotion.debugReduce = null);

  testWidgets('progress, pebbles, and me stay off sage in rose and sand', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final id in ['rose', 'sand']) {
      for (final dark in [false, true]) {
        final palette = SnapPalettes.resolve(id, dark: dark);
        final where = '$id ${dark ? 'dark' : 'light'}';
        final now = DateTime.now();
        final db = SnapFastDb.memory();
        await _seed(db, now);
        await tester.pumpWidget(_app(
          Settings(
            onboarded: true,
            healthAck: true,
            haptics: false,
            theme: dark ? 'dark' : 'light',
            palette: id,
            premium: true,
            activeFastStartMs: now.subtract(const Duration(hours: 5)).millisecondsSinceEpoch,
          ),
          db,
        ));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        _quiet(tester);

        await _open(tester, '/progress', 'Progress');
        await tester.ensureVisible(find.byKey(const Key('progress-curve')));
        await tester.pump(const Duration(milliseconds: 200));
        await _audit(tester, where, 'progress', palette.fasting, sage);
        for (final metric in ['Calories', 'Fasting', 'Water', 'Weight']) {
          final pill = find.widgetWithText(PillButton, metric);
          await _reveal(tester, pill);
          tester.widget<PillButton>(pill).onPress?.call();
          await tester.pump(const Duration(milliseconds: 200));
          await _audit(tester, where, 'progress $metric', palette.fasting, sage);
        }
        await _reveal(tester, find.byKey(const Key('steady-days')));
        await _audit(tester, where, 'progress steady days', palette.fasting, sage);

        await _open(tester, '/me/pebbles', 'Pebbles');
        expect(find.byType(PebbleBadge), findsWidgets, reason: '$where paints pebbles');
        await tester.ensureVisible(find.byType(PebbleBadge).first);
        await tester.pump(const Duration(milliseconds: 200));
        await _audit(tester, where, 'pebbles', palette.fasting, sage);
        await _scroll(tester);
        await _audit(tester, where, 'pebbles scrolled', palette.fasting, sage);

        await _open(tester, '/me', 'Me');
        expect(find.byType(HairlineCard), findsWidgets, reason: '$where paints Me cards');
        await _audit(tester, where, 'me', palette.fasting, sage);
        await _scroll(tester);
        await _audit(tester, where, 'me scrolled', palette.fasting, sage);

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
  });

  testWidgets('the snap viewfinder is a palette shutter in every theme and gentle', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final id in ['sage', 'rose', 'sand']) {
      for (final dark in [false, true]) {
        for (final gentle in [false, true]) {
          final palette = SnapPalettes.resolve(id, dark: dark);
          final where = '$id ${dark ? 'dark' : 'light'} gentle=$gentle';
          await tester.pumpWidget(_snap(dark: dark, palette: id, gentle: gentle));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          _quiet(tester);
          expect(find.byType(ShutterMark), findsOneWidget, reason: where);
          expect(find.byType(SnapMark), findsNothing, reason: where);
          expect(find.bySemanticsLabel('Camera'), findsOneWidget, reason: where);
          final bytes = await _capture(tester);
          expect(_nearest(bytes, palette.fasting), lessThanOrEqualTo(8), reason: '$where never paints its fasting accent');
          if (id != 'sage') {
            expect(_sageHit(bytes, sage), isNull, reason: '$where shutter leaked sage');
          }
          expect(_sageHit(bytes, purple), isNull, reason: '$where shutter still uses brand purple');
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(milliseconds: 50));
        }
      }
    }
  });
}

Future<void> _seed(SnapFastDb db, DateTime now) async {
  for (var i = 0; i < 6; i++) {
    await db.insertMeal(MealRowsCompanion.insert(
      timestamp: now.subtract(Duration(days: i, hours: 4)).millisecondsSinceEpoch,
      name: 'Oats',
      calories: 480,
      proteinG: 16,
      carbsG: 60,
      fatG: 12,
    ));
    await db.insertWater(now.subtract(Duration(days: i, hours: 2)).millisecondsSinceEpoch, 400);
  }
  await db.insertFast(FastRowsCompanion.insert(
    startMs: now.subtract(const Duration(hours: 18)).millisecondsSinceEpoch,
    endMs: Value(now.subtract(const Duration(hours: 2)).millisecondsSinceEpoch),
    targetHours: 16,
    protocolId: '16:8',
  ));
  await db.insertWeight(now.subtract(const Duration(days: 5)).millisecondsSinceEpoch, 72);
  await db.insertWeight(now.millisecondsSinceEpoch, 71.4);
  await db.unlockMilestone('first_fast', now.millisecondsSinceEpoch);
}

Widget _app(Settings settings, SnapFastDb db) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db),
    ],
    child: const RepaintBoundary(key: Key('leak-screen'), child: SnapFastApp()),
  );
}

Widget _snap({required bool dark, required String palette, required bool gentle}) {
  final tone = SnapPalettes.resolve(palette, dark: dark);
  final base = dark ? SnapThemes.dark : SnapThemes.light;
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
      key: const Key('leak-screen'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
        home: SnapPaletteScope(
          palette: tone,
          child: SnapCanvas(
            dark: dark,
            child: FTheme(
              data: FThemeData(
                touch: true,
                debugLabel: base.debugLabel,
                colors: base.colors.copyWith(primary: tone.fasting, primaryForeground: tone.ink),
                typography: base.typography,
              ),
              child: const FScaffold(child: SnapScreen()),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _open(WidgetTester tester, String route, String title) async {
  final router = GoRouter.of(tester.element(find.byType(FScaffold).last));
  router.go(route);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  _quiet(tester);
  final loc = router.routeInformationProvider.value.uri.toString();
  expect(loc, contains(route), reason: 'landed on $loc');
  expect(find.text(title), findsWidgets, reason: route);
}

Finder _pageScrollable() {
  Element? best;
  var bestHeight = -1.0;
  for (final element in find.byType(Scrollable).evaluate()) {
    final widget = element.widget as Scrollable;
    if (widget.axisDirection != AxisDirection.down) continue;
    final box = element.renderObject;
    final height = box is RenderBox && box.hasSize ? box.size.height : 0.0;
    if (height > bestHeight) {
      bestHeight = height;
      best = element;
    }
  }
  expect(best, isNotNull, reason: 'a vertical page scroller');
  final target = best!;
  return find.byElementPredicate((element) => identical(element, target));
}

Future<void> _scroll(WidgetTester tester) async {
  await tester.drag(_pageScrollable(), const Offset(0, -420));
  await tester.pump(const Duration(milliseconds: 200));
  _quiet(tester);
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.drag(_pageScrollable(), const Offset(0, 5000));
  await tester.pump(const Duration(milliseconds: 80));
  _quiet(tester);
  for (var i = 0; i < 16 && finder.evaluate().isEmpty; i++) {
    await tester.drag(_pageScrollable(), const Offset(0, -260));
    await tester.pump(const Duration(milliseconds: 50));
    _quiet(tester);
  }
  expect(finder, findsWidgets);
  await tester.ensureVisible(finder);
}

Future<void> _audit(WidgetTester tester, String where, String screen, Color accent, List<Color> sage) async {
  _walk(tester.element(find.byType(FScaffold).last), '$where $screen', sage);
  final bytes = await _capture(tester);
  expect(_nearest(bytes, accent), lessThanOrEqualTo(8), reason: '$where $screen never paints its fasting accent');
  final hit = _sageHit(bytes, sage);
  expect(hit, isNull, reason: '$where $screen leaked ${hit ?? ''}');
}

void _walk(Element root, String where, List<Color> sage) {
  void visit(Element element) {
    for (final color in _colorsOf(element.widget)) {
      for (final token in sage) {
        if (_near(color, token) == 0) {
          fail('$where uses sage ${_hex(token)} on ${element.widget.runtimeType}');
        }
      }
    }
    element.visitChildren(visit);
  }

  visit(root);
}

List<Color> _colorsOf(Widget widget) {
  if (widget is Icon && widget.color != null) return [widget.color!];
  if (widget is Text) {
    final color = widget.style?.color;
    return color == null ? const [] : [color];
  }
  if (widget is ColoredBox) return [widget.color];
  if (widget is DecoratedBox && widget.decoration is BoxDecoration) {
    return _boxColors(widget.decoration as BoxDecoration);
  }
  if (widget is Container && widget.decoration is BoxDecoration) {
    return _boxColors(widget.decoration as BoxDecoration);
  }
  return const [];
}

List<Color> _boxColors(BoxDecoration box) {
  final found = <Color>[];
  if (box.color != null) found.add(box.color!);
  final gradient = box.gradient;
  if (gradient is LinearGradient) found.addAll(gradient.colors);
  if (gradient is RadialGradient) found.addAll(gradient.colors);
  final border = box.border;
  if (border is Border) {
    found.addAll([border.top.color, border.right.color, border.bottom.color, border.left.color]);
  }
  if (box.boxShadow != null) {
    for (final shadow in box.boxShadow!) {
      found.add(shadow.color);
    }
  }
  return found;
}

void _quiet(WidgetTester tester) {
  final error = tester.takeException();
  if (error != null && !error.toString().contains('GlobalKey') && !error.toString().contains('MissingPlugin')) {
    fail('$error');
  }
}

Future<({ByteData data, int width, int height})> _capture(WidgetTester tester) async {
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('leak-screen')));
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1));
  final bytes = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.rawRgba));
  expect(bytes, isNotNull);
  return (data: bytes!, width: image!.width, height: image.height);
}

int _chan(Color color, int shift) => (color.toARGB32() >> shift) & 0xFF;

int _near(Color a, Color b) {
  final dr = (_chan(a, 16) - _chan(b, 16)).abs();
  final dg = (_chan(a, 8) - _chan(b, 8)).abs();
  final db = (_chan(a, 0) - _chan(b, 0)).abs();
  return math.max(dr, math.max(dg, db));
}

String _hex(Color color) => color.toARGB32().toRadixString(16);

int _nearest(({ByteData data, int width, int height}) frame, Color target) {
  var best = 255;
  for (var y = 0; y < frame.height; y += 2) {
    for (var x = 0; x < frame.width; x += 2) {
      final gap = _near(_pixel(frame, x, y), target);
      if (gap < best) best = gap;
      if (best == 0) return 0;
    }
  }
  return best;
}

String? _sageHit(({ByteData data, int width, int height}) frame, List<Color> sage) {
  for (var y = 0; y < frame.height; y += 2) {
    for (var x = 0; x < frame.width; x += 2) {
      final pixel = _pixel(frame, x, y);
      for (final token in sage) {
        if (_near(pixel, token) <= 12) return '${_hex(token)} at $x,$y';
      }
    }
  }
  return null;
}

Color _pixel(({ByteData data, int width, int height}) frame, int x, int y) {
  final i = (y * frame.width + x) * 4;
  return Color.fromARGB(255, frame.data.getUint8(i), frame.data.getUint8(i + 1), frame.data.getUint8(i + 2));
}
