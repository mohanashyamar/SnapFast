import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../platform/haptics.dart';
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
  final double size;
  final double centerSize;
  final Key? ringKey;
  final Key? centerKey;
  final List<int> marks;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return SizedBox(
      key: ringKey,
      width: size,
      height: size,
      child: RepaintBoundary(
        child: _RingMotion(
          progress: progress.clamp(0, 1.15),
          elapsedHours: elapsedHours,
          goalHours: goalHours <= 0 ? 16 : goalHours,
          color: color,
          track: color.withValues(alpha: 0.16),
          marks: marks,
          tick: colors.label,
          disc: colors.card,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(center, key: centerKey, style: SnapType.figures(SnapType.displayTimer.copyWith(color: color, fontSize: centerSize))),
                  const SizedBox(height: 4),
                  Text(subtitle, style: SnapType.caption.copyWith(color: colors.label)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingMotion extends StatelessWidget {
  const _RingMotion({
    required this.progress,
    required this.elapsedHours,
    required this.goalHours,
    required this.color,
    required this.track,
    required this.marks,
    required this.tick,
    required this.disc,
    required this.child,
  });

  final double progress;
  final double elapsedHours;
  final int goalHours;
  final Color color;
  final Color track;
  final List<int> marks;
  final Color tick;
  final Color disc;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = HapticsService.reduceMotionOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? progress : 0, end: progress),
      duration: reduce ? Duration.zero : const Duration(milliseconds: 640),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => CustomPaint(
        painter: _RingPainter(progress: value, elapsedHours: elapsedHours, goalHours: goalHours, color: color, track: track, marks: marks, tick: tick, disc: disc),
        child: child,
      ),
      child: child,
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.elapsedHours, required this.goalHours, required this.color, required this.track, required this.marks, required this.tick, required this.disc});

  final double progress;
  final double elapsedHours;
  final int goalHours;
  final Color color;
  final Color track;
  final List<int> marks;
  final Color tick;
  final Color disc;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    final wellRadius = radius - 16;
    final well = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.alphaBlend(color.withValues(alpha: 0.2), disc), disc],
      ).createShader(Rect.fromCircle(center: c, radius: wellRadius));
    canvas.drawCircle(c, wellRadius, well);
    final whisper = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.24);
    canvas.drawArc(Rect.fromCircle(center: c + const Offset(-6, 8), radius: wellRadius * 0.5), -0.5, 1.7, false, whisper);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.34), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: c, radius: radius));
    canvas.drawCircle(c, radius * 0.78, glow);
    canvas.drawCircle(c, radius, stroke..color = track);
    final sweep = 2 * math.pi * progress.clamp(0, 1);
    canvas.drawArc(Rect.fromCircle(center: c, radius: radius), -math.pi / 2, sweep, false, stroke..color = color..strokeWidth = 14);
    canvas.drawArc(Rect.fromCircle(center: c, radius: radius), -math.pi / 2, sweep, false, stroke..color = color..strokeWidth = 7);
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
      old.progress != progress || old.elapsedHours != elapsedHours || old.goalHours != goalHours || old.color != color || old.marks != marks || old.disc != disc;
}
