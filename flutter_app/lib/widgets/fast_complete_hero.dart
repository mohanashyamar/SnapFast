import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:motor/motor.dart';

import '../domain/rhythm.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';

/// Hours inside the completed dial. Gentle and faith stay free of digits.
String? fastCompleteDuration(double? hours, {required bool gentle}) {
  if (gentle || hours == null) return null;
  final nearest = hours.roundToDouble();
  final shown = (hours - nearest).abs() < 0.05 ? nearest : (hours * 10).round() / 10;
  final text = shown == shown.roundToDouble() ? shown.toStringAsFixed(0) : shown.toStringAsFixed(1);
  return '$text h';
}

/// The still at the end of a completed fast.
///
/// A recessed dial, not a filled disc. The ring closes in one spring sweep
/// unless motion is reduced, which paints the finished frame at once.
class FastCompleteHero extends StatelessWidget {
  const FastCompleteHero({super.key, required this.line, this.hours, this.gentle = false, this.finish = DialFinish.obsidian});

  final String line;
  final double? hours;
  final bool gentle;
  final DialFinish finish;

  /// Tests force the spring on or off. Reduced motion still wins.
  static bool? debugSpring;

  bool _springs(BuildContext context) {
    final allowed = !SnapMotion.reduced(context);
    final forced = debugSpring;
    if (forced != null) return forced && allowed;
    return allowed && Platform.environment['FLUTTER_TEST'] != 'true';
  }

  @override
  Widget build(BuildContext context) {
    if (!_springs(context)) return _frame(context, 1);
    return SingleMotionBuilder(
      motion: const Motion.smoothSpring(
        duration: SnapMotion.long,
        snapToEnd: true,
      ),
      from: 0,
      value: 1,
      builder: (context, sweep, _) => _frame(context, sweep),
    );
  }

  Widget _frame(BuildContext context, double sweep) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final duration = fastCompleteDuration(hours, gentle: gentle);
    final t = sweep.clamp(0.0, 1.0);
    // One rise while the ring closes, then a soft rest. It does not loop.
    final glow = 0.12 + 0.30 * math.sin(t * math.pi);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'Fast complete',
          excludeSemantics: true,
          child: SizedBox(
            key: const Key('fast-complete-hero'),
            width: 148,
            height: 148,
            child: CustomPaint(
              painter: _CompleteDialPainter(
                sweep: t,
                glow: glow,
                arc: palette.fasting,
                disc: colors.card,
                track: Color(finish.track),
              ),
              child: Center(child: _center(duration, colors, palette)),
            ),
          ),
        ),
        const SizedBox(height: SnapSpace.s3),
        Text(
          line,
          key: const Key('fast-complete-body'),
          textAlign: TextAlign.center,
          style: SnapType.figures(SnapType.body).copyWith(color: colors.text),
        ),
      ],
    );
  }

  Widget _center(String? duration, SnapColors colors, SnapPalette palette) {
    if (duration == null) {
      return Icon(
        FLucideIcons.check,
        key: const Key('fast-complete-check'),
        size: 36,
        color: palette.fasting,
      );
    }
    return Text(
      duration,
      key: const Key('fast-complete-center'),
      style: SnapType.figures(SnapType.stageTitle).copyWith(color: colors.text),
    );
  }
}

class _CompleteDialPainter extends CustomPainter {
  const _CompleteDialPainter({
    required this.sweep,
    required this.glow,
    required this.arc,
    required this.disc,
    required this.track,
  });

  final double sweep;
  final double glow;
  final Color arc;
  final Color disc;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 16;
    final well = radius - 16;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [arc.withValues(alpha: glow), arc.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius + 10));
    canvas.drawCircle(center, radius + 8, glowPaint);
    canvas.drawCircle(
      center,
      well,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.alphaBlend(arc.withValues(alpha: 0.14), disc), disc],
        ).createShader(Rect.fromCircle(center: center, radius: well)),
    );
    final rect = Rect.fromCircle(center: center, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, stroke..color = track);
    final lit = sweep.clamp(0.0, 1.0) * math.pi * 2;
    if (lit <= 0.001) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      lit,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..color = arc.withValues(alpha: 0.20 * glow / 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      lit,
      false,
      stroke
        ..color = arc
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(arc, const Color(0xFFFFFFFF), 0.38)!, arc],
        ).createShader(rect),
    );
    final angle = -math.pi / 2 + lit;
    final bead = Offset(center.dx + math.cos(angle) * radius, center.dy + math.sin(angle) * radius);
    canvas.drawCircle(bead, 8, Paint()..color = arc.withValues(alpha: 0.22));
    canvas.drawCircle(bead, 4.5, Paint()..color = arc);
    canvas.drawCircle(bead + const Offset(-1.2, -1.2), 1.4, Paint()..color = const Color(0xFFF2F5F7).withValues(alpha: 0.9));
  }

  @override
  bool shouldRepaint(_CompleteDialPainter oldDelegate) =>
      oldDelegate.sweep != sweep || oldDelegate.glow != glow || oldDelegate.arc != arc || oldDelegate.disc != disc || oldDelegate.track != track;
}
