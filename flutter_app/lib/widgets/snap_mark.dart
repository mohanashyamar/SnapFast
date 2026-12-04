import 'package:flutter/widgets.dart';

import '../theme/palettes.dart';
import '../theme/tokens.dart';

/// An original abstract mark: two arcs and a disc. No food, people, or symbols.
class SnapMark extends StatelessWidget {
  const SnapMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    final ink = SnapPalette.of(context).fasting;
    final quiet = SnapColors.of(context).label;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MarkPainter(ink: ink, quiet: quiet),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.ink, required this.quiet});

  final Color ink;
  final Color quiet;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final wash = Paint()
      ..shader = RadialGradient(
        colors: [ink.withValues(alpha: 0.22), ink.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r * 0.92, wash);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.12
      ..strokeCap = StrokeCap.round
      ..color = ink;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.62),
      -2.2,
      3.4,
      false,
      arc,
    );
    arc.color = quiet.withValues(alpha: 0.7);
    arc.strokeWidth = r * 0.06;
    canvas.drawArc(
      Rect.fromCircle(center: c + Offset(r * 0.08, r * 0.06), radius: r * 0.38),
      0.4,
      2.2,
      false,
      arc,
    );
    canvas.drawCircle(
      c + Offset(-r * 0.18, -r * 0.12),
      r * 0.08,
      Paint()..color = ink,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.quiet != quiet;
}
