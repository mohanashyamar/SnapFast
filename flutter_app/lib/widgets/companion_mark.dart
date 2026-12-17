import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';

/// Hero colours taken only from the active palette's fasting ink and the canvas.
/// The meal accent is a shared teal and is not used here, so Rose and Sand stay in their own family.
class CompanionPaint {
  const CompanionPaint._();

  static const sageAccents = <int>[0xFF9FD3BE, 0xFF3F6F5E, 0xFF0B3A2D, 0xFF7EC8E3, 0xFF0C6E93];

  static List<Color> heroStops(SnapPalette palette, SnapColors colors) {
    return [
      Color.alphaBlend(palette.fasting.withValues(alpha: 0.96), colors.canvas),
      Color.alphaBlend(palette.fasting.withValues(alpha: 0.86), colors.card),
    ];
  }

  static List<Color> markColors(SnapPalette palette) {
    final highlight = Color.alphaBlend(const Color(0xFFFFFFFF).withValues(alpha: 0.34), palette.fasting);
    return [palette.fasting, highlight, palette.ink];
  }

  static ({Color fill, Color icon}) sendPair({required bool enabled, required SnapPalette palette, required SnapColors colors}) {
    if (enabled) return (fill: palette.fasting, icon: palette.ink);
    return (fill: colors.sheet, icon: colors.text);
  }

  static Color titleOn(SnapPalette palette, SnapColors colors) {
    final stops = heroStops(palette, colors);
    Color best = palette.ink;
    var bestScore = -1.0;
    for (final candidate in [palette.ink, colors.text, const Color(0xFF0A0D10), const Color(0xFFF2F5F7)]) {
      final score = stops.map((stop) => contrast(candidate, stop)).reduce(math.min);
      if (score > bestScore) {
        bestScore = score;
        best = candidate;
      }
    }
    return best;
  }

  static bool isSageFasting(Color color) {
    final argb = color.toARGB32();
    return argb == 0xFF9FD3BE || argb == 0xFF3F6F5E || argb == 0xFF0B3A2D;
  }

  static bool isSageAccent(Color color) {
    final argb = color.toARGB32();
    for (final sage in sageAccents) {
      if (argb == sage || _near(argb, sage)) return true;
    }
    return false;
  }

  static bool _near(int argb, int sage) {
    final dr = ((argb >> 16) & 0xFF) - ((sage >> 16) & 0xFF);
    final dg = ((argb >> 8) & 0xFF) - ((sage >> 8) & 0xFF);
    final db = (argb & 0xFF) - (sage & 0xFF);
    return dr * dr + dg * dg + db * db < 32 * 32;
  }

  static double contrast(Color a, Color b) {
    final hi = math.max(_lum(a), _lum(b));
    final lo = math.min(_lum(a), _lum(b));
    return (hi + 0.05) / (lo + 0.05);
  }

  static double _lum(Color color) {
    double f(double channel) {
      final v = channel <= 1 ? channel : channel / 255;
      return v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    }
    return 0.2126 * f(color.r) + 0.7152 * f(color.g) + 0.0722 * f(color.b);
  }
}

/// A code-drawn pebble. No stock art and no religious mark.
class CompanionMark extends StatelessWidget {
  const CompanionMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = CompanionPaint.markColors(palette);
    return SizedBox(
      key: const Key('companion-mark'),
      width: size,
      height: size,
      child: CustomPaint(painter: _MarkPainter(fasting: colors[0], highlight: colors[1], ink: colors[2])),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.fasting, required this.highlight, required this.ink});

  final Color fasting;
  final Color highlight;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final center = Offset(side / 2, side / 2);
    canvas.drawCircle(center, side * 0.46, Paint()..color = fasting);
    canvas.drawCircle(center.translate(side * 0.12, -side * 0.08), side * 0.22, Paint()..color = highlight);
    final arc = Path()
      ..addArc(
        Rect.fromCircle(center: center.translate(0, side * 0.08), radius: side * 0.18),
        0.3,
        2.4,
      );
    canvas.drawPath(
      arc,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.045
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) {
    return oldDelegate.fasting != fasting || oldDelegate.highlight != highlight || oldDelegate.ink != ink;
  }
}

class CompanionArrive extends StatelessWidget {
  const CompanionArrive({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduced = SnapMotion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: SnapMotion.span(context, SnapMotion.medium),
      curve: SnapMotion.enter,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(offset: Offset(0, (1 - value) * 8), child: child),
        );
      },
      child: child,
    );
  }
}
