import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/palettes.dart';
import '../theme/tokens.dart';

class FastRing extends StatelessWidget {
  const FastRing({
    super.key,
    required this.progress,
    required this.elapsedHours,
    required this.goalHours,
    required this.center,
    required this.subtitle,
    required this.color,
    this.trackColor,
    this.size = 240,
    this.centerSize = 40,
    this.ringKey = const Key('fast-ring'),
    this.centerKey = const Key('fast-center'),
    this.marks = const [4, 12, 18, 24],
  });

  final double progress;
  final double elapsedHours;
  final int goalHours;
  final String center;
  final String subtitle;
  final Color color;
  final Color? trackColor;
  final double size;
  final double centerSize;
  final Key? ringKey;
  final Key? centerKey;
  final List<int> marks;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final track = trackColor ??
        Color.alphaBlend(
          color.withValues(alpha: colors.dark ? 0.40 : 0.50),
          colors.dark ? colors.card : const Color(0xFFFFFFFF),
        );
    final goal = goalHours <= 0 ? 16 : goalHours;
    return Semantics(
      container: true,
      label: fastRingLabel(center: center, subtitle: subtitle, goalHours: goal),
      excludeSemantics: true,
      child: SizedBox(
      key: ringKey,
      width: size,
      height: size,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _RingPainter(
            progress: progress.clamp(0, 1.15),
            elapsedHours: elapsedHours,
            goalHours: goalHours <= 0 ? 16 : goalHours,
            color: color,
            glow: palette.glow,
            depth: palette.depth,
            track: track,
            marks: marks,
            tick: colors.label,
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    center,
                    key: centerKey,
                    style: SnapType.figures(SnapType.displayTimer.copyWith(color: color, fontSize: centerSize, height: 1, letterSpacing: -0.6)),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: SnapType.caption.copyWith(color: colors.label)),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// Spoken name for the timer ring. The painter itself has no text.
String fastRingLabel({required String center, required String subtitle, required int goalHours}) {
  final goal = goalHours <= 0 ? 16 : goalHours;
  if (center.contains(':')) return '$subtitle. $center remaining of $goal hours.';
  if (center == 'Eating' || center == 'Fasting') return '$center. $subtitle';
  return '$subtitle. $center';
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.elapsedHours, required this.goalHours, required this.color, required this.glow, required this.depth, required this.track, required this.marks, required this.tick});

  final double progress;
  final double elapsedHours;
  final int goalHours;
  final Color color;
  final Color glow;
  final Color depth;
  final Color track;
  final List<int> marks;
  final Color tick;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 18;
    final rect = Rect.fromCircle(center: c, radius: radius);
    canvas.drawCircle(
      c,
      radius * 0.72,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.42), color.withValues(alpha: 0.08)],
        ).createShader(Rect.fromCircle(center: c, radius: radius * 0.9)),
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, radius, stroke..color = track);
    final sweep = 2 * math.pi * progress.clamp(0, 1);
    if (sweep > 0.02) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 26
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        stroke
          ..strokeWidth = 18
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [glow, color, depth],
          ).createShader(rect),
      );
      final angle = -math.pi / 2 + sweep;
      final spot = Offset(c.dx + math.cos(angle) * radius, c.dy + math.sin(angle) * radius);
      canvas.drawCircle(spot, 8, Paint()..color = color.withValues(alpha: 0.22));
      canvas.drawCircle(spot, 4.5, Paint()..color = color);
    }
    final mark = Paint()
      ..color = tick
      ..strokeWidth = 2;
    for (final hour in marks) {
      if (hour >= goalHours) continue;
      final a = -math.pi / 2 + 2 * math.pi * (hour / goalHours);
      final inner = Offset(c.dx + math.cos(a) * (radius - 8), c.dy + math.sin(a) * (radius - 8));
      final outer = Offset(c.dx + math.cos(a) * (radius + 8), c.dy + math.sin(a) * (radius + 8));
      canvas.drawLine(inner, outer, mark);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.elapsedHours != elapsedHours || old.goalHours != goalHours || old.color != color || old.glow != glow || old.depth != depth || old.track != track || old.marks != marks;
}
