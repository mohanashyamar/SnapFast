import 'package:flutter/widgets.dart';

import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';

/// Hero colours taken only from the active palette and the canvas tokens.
class CompanionPaint {
  const CompanionPaint._();

  static List<Color> heroStops(SnapPalette palette, SnapColors colors) {
    return [
      Color.alphaBlend(palette.fasting.withValues(alpha: 0.88), colors.canvas),
      Color.alphaBlend(palette.meal.withValues(alpha: 0.62), colors.card),
    ];
  }

  static bool isSageFasting(Color color) {
    final argb = color.toARGB32();
    return argb == 0xFF9FD3BE || argb == 0xFF3F6F5E || argb == 0xFF0B3A2D;
  }
}

/// A code-drawn pebble. No stock art and no religious mark.
class CompanionMark extends StatelessWidget {
  const CompanionMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    return SizedBox(
      key: const Key('companion-mark'),
      width: size,
      height: size,
      child: CustomPaint(painter: _MarkPainter(fasting: palette.fasting, meal: palette.meal, ink: palette.ink)),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.fasting, required this.meal, required this.ink});

  final Color fasting;
  final Color meal;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final center = Offset(side / 2, side / 2);
    canvas.drawCircle(center, side * 0.46, Paint()..color = fasting);
    canvas.drawCircle(center.translate(side * 0.12, -side * 0.08), side * 0.22, Paint()..color = meal);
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
    return oldDelegate.fasting != fasting || oldDelegate.meal != meal || oldDelegate.ink != ink;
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
