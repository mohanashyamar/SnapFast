import 'dart:math' as math;

import 'package:flutter/widgets.dart';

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
            track: trackColor ?? color.withValues(alpha: 0.16),
            marks: marks,
            tick: colors.label,
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(center, key: centerKey, style: SnapType.figures(TextStyle(color: color, fontSize: centerSize, fontWeight: FontWeight.w500))),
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
  _RingPainter({required this.progress, required this.elapsedHours, required this.goalHours, required this.color, required this.track, required this.marks, required this.tick});

  final double progress;
  final double elapsedHours;
  final int goalHours;
  final Color color;
  final Color track;
  final List<int> marks;
  final Color tick;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: c, radius: radius));
    canvas.drawCircle(c, radius * 0.78, glow);
    canvas.drawCircle(c, radius, stroke..color = track);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0, 1),
      false,
      stroke..color = color,
    );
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
      old.progress != progress || old.elapsedHours != elapsedHours || old.goalHours != goalHours || old.color != color || old.track != track || old.marks != marks;
}
