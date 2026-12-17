import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/rhythm.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/snap_motion.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/chrome.dart';
import 'package:snapfast/widgets/day_glyph.dart';
import 'package:snapfast/widgets/fast_ring.dart';
import 'package:snapfast/widgets/stage_dial.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('rose and sand paint no sage accent', (tester) async {
    SnapMotion.debugReduce = true;
    addTearDown(() => SnapMotion.debugReduce = null);
    const sage = <Color>[
      SnapTokens.fasting,
      SnapTokens.fastingLight,
      SnapTokens.meal,
      Color(0xFF9FD3BE),
      Color(0xFF7EC8E3),
      Color(0xFF3F6F5E),
      Color(0xFF0C6E93),
      Color(0xFF1FBF86),
    ];
    for (final id in ['sage', 'rose', 'sand']) {
      for (final dark in [true, false]) {
        final palette = SnapPalettes.resolve(id, dark: dark);
        final colors = dark ? SnapColors.darkColors : SnapColors.lightColors;
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: SnapCanvas(
              dark: dark,
              child: FTheme(
                data: dark ? SnapThemes.dark : SnapThemes.light,
                child: SnapPaletteScope(
                  palette: palette,
                  child: RepaintBoundary(
                    key: const Key('leak-frame'),
                    child: ColoredBox(
                      color: colors.canvas,
                      child: SizedBox(
                        width: 280,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PageWash(
                              child: HeroWash(
                                child: StageDial(
                                  hours: 6,
                                  stages: const [Stage.fed, Stage.early, Stage.fatBurn],
                                  finish: DialFinish.obsidian,
                                  headline: 'Settling in',
                                  center: '6:00',
                                  onTap: _quiet,
                                  size: 200,
                                  arc: palette.fasting,
                                ),
                              ),
                            ),
                            FastRing(
                              progress: 0.4,
                              elapsedHours: 6,
                              goalHours: 16,
                              center: '6:00',
                              subtitle: 'Settling in',
                              color: palette.fasting,
                              size: 160,
                            ),
                            const HairlineCard(child: Text('Rhythm')),
                            const DayGlyph(mark: DayMark.good, today: true, size: 28),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('leak-frame')));
        final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1));
        final bytes = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.rawRgba));
        expect(bytes, isNotNull, reason: '$id dark=$dark');
        final nearest = _nearest(bytes!, image!.width, image.height, palette.fasting);
        expect(nearest, lessThanOrEqualTo(8), reason: '$id dark=$dark never paints its fasting accent (nearest $nearest)');
        if (id != 'sage') {
          final hit = _sageHit(bytes, image.width, image.height, sage);
          expect(hit, isNull, reason: '$id dark=$dark leaked ${hit ?? ''}');
        }
      }
    }
  });
}

void _quiet() {}

int _chan(Color color, int shift) => (color.toARGB32() >> shift) & 0xFF;

int _near(Color a, Color b) {
  final dr = (_chan(a, 16) - _chan(b, 16)).abs();
  final dg = (_chan(a, 8) - _chan(b, 8)).abs();
  final db = (_chan(a, 0) - _chan(b, 0)).abs();
  return math.max(dr, math.max(dg, db));
}

Color _pixel(ByteData data, int width, int x, int y) {
  final i = (y * width + x) * 4;
  return Color.fromARGB(255, data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2));
}

int _nearest(ByteData data, int width, int height, Color target) {
  var best = 255;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final gap = _near(_pixel(data, width, x, y), target);
      if (gap < best) best = gap;
      if (best == 0) return 0;
    }
  }
  return best;
}

String? _sageHit(ByteData data, int width, int height, List<Color> sage) {
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final pixel = _pixel(data, width, x, y);
      for (final token in sage) {
        if (_near(pixel, token) <= 12) return '${token.toARGB32().toRadixString(16)} at $x,$y';
      }
    }
  }
  return null;
}
