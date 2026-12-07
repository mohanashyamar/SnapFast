import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/palettes.dart';
import '../theme/tokens.dart';

/// Original abstract scenes. Arcs and discs only. No people, food, or symbols.
class SnapScene extends StatelessWidget {
  const SnapScene({super.key, required this.seed, this.size = 168});

  final int seed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ink = SnapPalette.of(context).fasting;
    final quiet = SnapColors.of(context).label;
    final paper = SnapColors.of(context).card;
    return SizedBox(
      width: size,
      height: size * 0.72,
      child: CustomPaint(painter: _ScenePainter(seed: seed, ink: ink, quiet: quiet, paper: paper)),
    );
  }
}

/// The SnapFast mark: a rounded plate, an open aperture, and an arrow on the right.
class SnapMark extends StatelessWidget {
  const SnapMark({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MarkPainter(
          ink: SnapColors.of(context).brandPurple,
          paper: SnapColors.of(context).card,
        ),
      ),
    );
  }
}

class MealMark extends StatelessWidget {
  const MealMark({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    final ink = SnapPalette.of(context).meal;
    final paper = SnapColors.of(context).sheet;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _MealPainter(ink: ink, paper: paper)),
    );
  }
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter({required this.seed, required this.ink, required this.quiet, required this.paper});

  final int seed;
  final Color ink;
  final Color quiet;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final plate = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.04, size.height * 0.06, size.width * 0.92, size.height * 0.88),
      Radius.circular(r * 0.42),
    );
    canvas.drawRRect(plate, Paint()..color = paper);
    canvas.drawCircle(c + Offset(r * 0.34, -r * 0.22), r * 0.52, Paint()..color = ink.withValues(alpha: 0.18));
    canvas.drawCircle(c + Offset(-r * 0.28, r * 0.2), r * 0.4, Paint()..color = ink.withValues(alpha: 0.32));
    canvas.drawRRect(plate, Paint()..shader = RadialGradient(colors: [ink.withValues(alpha: 0.08), ink.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r)));
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.1
      ..color = ink;
    canvas.drawCircle(c, r * 0.78, Paint()..color = ink.withValues(alpha: 0.08));
    switch (seed % 6) {
      case 0:
        canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.58), -2.6, 4.2, false, arc);
        canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.36), 0.4, 2.2, false, arc..strokeWidth = r * 0.05);
        canvas.drawCircle(c, r * 0.12, Paint()..color = ink);
        canvas.drawCircle(c + Offset(r * 0.5, -r * 0.28), r * 0.07, Paint()..color = quiet);
      case 1:
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(c + Offset((i - 1) * r * 0.42, math.sin(i.toDouble()) * r * 0.08), r * (0.22 - i * 0.03), Paint()..color = ink.withValues(alpha: 0.35 + i * 0.2));
        }
      case 2:
        final wave = Path();
        wave.moveTo(size.width * 0.12, c.dy);
        wave.cubicTo(size.width * 0.32, c.dy - r * 0.45, size.width * 0.48, c.dy + r * 0.45, size.width * 0.88, c.dy);
        canvas.drawPath(wave, arc);
        canvas.drawCircle(Offset(size.width * 0.72, c.dy - r * 0.28), r * 0.08, Paint()..color = quiet);
      case 3:
        canvas.drawArc(Rect.fromCircle(center: c + Offset(0, r * 0.08), radius: r * 0.5), math.pi, math.pi, false, arc);
        canvas.drawCircle(c + Offset(0, -r * 0.05), r * 0.08, Paint()..color = ink);
      case 4:
        for (var i = 0; i < 4; i++) {
          final h = r * (0.35 + (i % 3) * 0.18);
          final x = size.width * (0.22 + i * 0.16);
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x, c.dy + r * 0.2 - h, r * 0.16, h), const Radius.circular(8)),
            Paint()..color = i.isEven ? ink : quiet.withValues(alpha: 0.7),
          );
        }
      default:
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(Offset(size.width * (0.18 + i * 0.16), c.dy + math.sin(i.toDouble()) * r * 0.18), i == 4 ? r * 0.1 : r * 0.05, Paint()..color = i == 4 ? ink : quiet);
        }
        canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.55), -0.4, 1.2, false, arc..color = ink.withValues(alpha: 0.7));
    }
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) => oldDelegate.seed != seed || oldDelegate.ink != ink || oldDelegate.quiet != quiet || oldDelegate.paper != paper;
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({required this.ink, required this.paper});

  final Color ink;
  final Color paper;

  /// Horizontal mirror of the old left-side bead at -2.5 rad. The arrow sits on the right.
  static const _start = 2.5 - math.pi;
  static const _sweep = -4.4;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCircle(center: c, radius: r * 0.96), Radius.circular(r * 0.42)),
      Paint()..color = paper,
    );
    canvas.drawCircle(c + Offset(-r * 0.22, -r * 0.18), r * 0.62, Paint()..color = ink.withValues(alpha: 0.16));
    canvas.drawCircle(c + Offset(r * 0.28, r * 0.24), r * 0.38, Paint()..color = ink.withValues(alpha: 0.28));
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.16
      ..color = ink;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.58), _start, _sweep, false, ring);
    canvas.drawCircle(c, r * 0.16, Paint()..color = ink);
    final tip = Offset(c.dx + math.cos(_start) * r * 0.58, c.dy + math.sin(_start) * r * 0.58);
    final tail = tip + Offset(r * 0.22, 0);
    final wing = r * 0.13;
    canvas.drawCircle(tip + Offset(r * 0.08, 0), r * 0.18, Paint()..color = ink.withValues(alpha: 0.28));
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(tail.dx, tip.dy - wing)
        ..lineTo(tail.dx, tip.dy + wing)
        ..close(),
      Paint()..color = ink,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => oldDelegate.ink != ink || oldDelegate.paper != paper;
}

class _MealPainter extends CustomPainter {
  const _MealPainter({required this.ink, required this.paper});

  final Color ink;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = size.center(Offset.zero);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(r * 0.45)), Paint()..color = paper);
    canvas.drawCircle(c + Offset(-r * 0.12, r * 0.04), r * 0.46, Paint()..color = ink.withValues(alpha: 0.9));
    canvas.drawCircle(c + Offset(r * 0.24, -r * 0.16), r * 0.24, Paint()..color = ink.withValues(alpha: 0.5));
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.62),
      -2.2,
      4.2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.08
        ..strokeCap = StrokeCap.round
        ..color = ink,
    );
  }

  @override
  bool shouldRepaint(_MealPainter oldDelegate) => oldDelegate.ink != ink || oldDelegate.paper != paper;
}
