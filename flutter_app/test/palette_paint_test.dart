import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/features/anchor_meal_card.dart';
import 'package:snapfast/features/onboarding_screen.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('sand companion stays brown and is not a sage tone', () {
    for (final dark in [false, true]) {
      final sand = SnapPalettes.resolve('sand', dark: dark);
      final rose = SnapPalettes.resolve('rose', dark: dark);
      final sage = SnapPalettes.resolve('sage', dark: dark);
      expect(sand.companion, isNot(sand.meal));
      expect(rose.companion, rose.meal);
      for (final tone in [sand.companion, sand.fasting, rose.companion, rose.fasting]) {
        expect(_nearSage(tone), isFalse, reason: '${tone.toARGB32().toRadixString(16)} dark=$dark');
        expect(tone, isNot(sage.fasting));
        expect(tone, isNot(sage.meal));
        expect(tone, isNot(SnapTokens.fasting));
        expect(tone, isNot(SnapTokens.fastingLight));
        expect(tone, isNot(SnapTokens.meal));
        expect(tone, isNot(SnapTokens.mealLight));
      }
      expect(_greenCyan(sand.companion), isFalse);
      expect(_greenCyan(sand.fasting), isFalse);
    }
  });

  testWidgets('rose and sand rings, dials, and progress use no sage colour', (tester) async {
    for (final id in ['rose', 'sand']) {
      for (final dark in [false, true]) {
        final palette = SnapPalettes.resolve(id, dark: dark);
        await tester.pumpWidget(Directionality(
          textDirection: TextDirection.ltr,
          child: SnapPaletteScope(
            palette: palette,
            child: SnapCanvas(
              dark: dark,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const RepaintBoundary(key: Key('paint-ring'), child: WelcomeRing(size: 160)),
                    const SizedBox(height: 8),
                    const SizedBox(
                      width: 220,
                      child: RepaintBoundary(
                        key: Key('paint-dial'),
                        child: WindowTimeline(start: 750, eatMinutes: 480, pin: 1200, onPin: _ignore),
                      ),
                    ),
                    const SizedBox(height: 8),
                    RepaintBoundary(
                      key: const Key('paint-progress'),
                      child: SizedBox(
                        width: 180,
                        height: 8,
                        child: Row(
                          children: [
                            Expanded(child: ColoredBox(color: palette.fasting)),
                            Expanded(child: ColoredBox(color: palette.companion)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ));
        await tester.pump();
        for (final key in const ['paint-ring', 'paint-dial', 'paint-progress']) {
          final sage = await tester.runAsync(() async {
            final image = await tester.renderObject<RenderRepaintBoundary>(find.byKey(Key(key))).toImage();
            return _sagePixel(image);
          });
          expect(sage, isNull, reason: '$id $key dark=$dark hit ${sage?.toRadixString(16)}');
        }
      }
    }
  });

  testWidgets('the welcome progress uses the active palette, not sage', (tester) async {
    for (final id in ['rose', 'sand']) {
      for (final dark in [false, true]) {
        final palette = SnapPalettes.resolve(id, dark: dark);
        final sage = SnapPalettes.resolve('sage', dark: dark);
        await tester.pumpWidget(ProviderScope(
          overrides: [
            settingsSeedProvider.overrideWithValue(Settings(palette: id, theme: dark ? 'dark' : 'light')),
            settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
            dbProvider.overrideWithValue(SnapFastDb.memory()),
          ],
          child: const SnapFastApp(),
        ));
        await tester.pump();
        final bars = tester.widgetList<Container>(find.descendant(of: find.byKey(const Key('ob-steps')), matching: find.byType(Container))).toList();
        expect(bars, isNotEmpty, reason: '$id progress dark=$dark');
        final active = bars.first.color;
        expect(active, palette.fasting, reason: '$id progress dark=$dark');
        expect(active, isNot(sage.fasting));
        expect(active, isNot(sage.meal));
        expect(_nearSage(active!), isFalse, reason: '$id progress dark=$dark');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 400));
      }
    }
  });
}

void _ignore(int _) {}

bool _nearSage(Color color) {
  const banned = [
    Color(0xFF3F6F5E),
    Color(0xFF0C6E93),
    Color(0xFF9FD3BE),
    Color(0xFF7EC8E3),
    Color(0xFF1FBF86),
    Color(0xFF0E7A56),
    Color(0xFF3CB4E8),
    Color(0xFF2F7A78),
    Color(0xFF7FB8B6),
  ];
  for (final tone in banned) {
    if (_distance(color, tone) < 28) return true;
  }
  return _greenCyan(color);
}

bool _greenCyan(Color color) {
  final max = math.max(color.r, math.max(color.g, color.b));
  final min = math.min(color.r, math.min(color.g, color.b));
  final delta = max - min;
  if (delta < 0.08 || color.a < 0.35) return false;
  final hue = max == color.r
      ? 60 * (((color.g - color.b) / delta) % 6)
      : max == color.g
          ? 60 * (((color.b - color.r) / delta) + 2)
          : 60 * (((color.r - color.g) / delta) + 4);
  final wrapped = hue < 0 ? hue + 360 : hue;
  return wrapped >= 70 && wrapped <= 200;
}

double _distance(Color a, Color b) {
  final dr = (a.r - b.r) * 255;
  final dg = (a.g - b.g) * 255;
  final db = (a.b - b.b) * 255;
  return math.sqrt(dr * dr + dg * dg + db * db);
}

Future<int?> _sagePixel(ui.Image image) async {
  final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (bytes == null) return null;
  final data = bytes.buffer.asUint8List();
  for (var i = 0; i < data.length; i += 4) {
    final color = Color.fromARGB(data[i + 3], data[i], data[i + 1], data[i + 2]);
    if (color.a < 0.35) continue;
    if (_nearSage(color)) return color.toARGB32();
  }
  return null;
}
