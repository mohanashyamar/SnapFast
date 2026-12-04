import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../domain/fasting.dart';
import '../domain/rhythm.dart';
import '../platform/haptics.dart';
import '../theme/tokens.dart';
import 'chrome.dart';

class StageAura extends StatefulWidget {
  const StageAura({super.key, required this.color, required this.animate, required this.child});

  final Color color;
  final bool animate;
  final Widget child;

  @override
  State<StageAura> createState() => _StageAuraState();
}

class _StageAuraState extends State<StageAura> with SingleTickerProviderStateMixin {
  AnimationController? _breath;

  @override
  void initState() {
    super.initState();
    if (widget.animate) _start();
  }

  void _start() {
    _breath = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(StageAura oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && _breath == null) _start();
    if (!widget.animate) {
      _breath?.dispose();
      _breath = null;
    }
  }

  @override
  void dispose() {
    _breath?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final breath = _breath;
    if (breath == null) {
      return CustomPaint(painter: _AuraPainter(color: widget.color, t: 0.5), child: widget.child);
    }
    return AnimatedBuilder(
      animation: breath,
      builder: (context, child) => CustomPaint(painter: _AuraPainter(color: widget.color, t: breath.value), child: child),
      child: widget.child,
    );
  }
}

class _AuraPainter extends CustomPainter {
  const _AuraPainter({required this.color, required this.t});

  final Color color;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * (0.42 + 0.06 * t);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.28 + 0.08 * t), color.withValues(alpha: 0)],
        stops: const [0.2, 1],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_AuraPainter oldDelegate) => oldDelegate.t != t || oldDelegate.color != color;
}

class StageDial extends StatelessWidget {
  const StageDial({
    super.key,
    required this.hours,
    required this.stages,
    required this.finish,
    required this.headline,
    required this.center,
    required this.onTap,
    this.size = 268,
    this.gentle = false,
    this.faith = false,
    this.cap = false,
    this.eating = false,
    this.arc,
  });

  final double hours;
  final List<Stage> stages;
  final DialFinish finish;
  final String headline;
  final String center;
  final VoidCallback onTap;
  final double size;
  final bool gentle;
  final bool faith;
  final bool cap;
  final bool eating;
  final Color? arc;

  @override
  Widget build(BuildContext context) {
    final quiet = gentle || faith || headline.isEmpty || headline == center;
    return Semantics(
      button: true,
      label: stageDialLabel(hours: hours, gentle: gentle, faith: faith, cap: cap, eating: eating),
      excludeSemantics: true,
      child: GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: RepaintBoundary(
          child: _SmoothArc(
            hours: hours,
            stages: stages,
            finish: finish,
            eating: eating,
            arc: arc ?? Color(finish.bead),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!quiet)
                  FittedBox(fit: BoxFit.scaleDown, child: Text(headline, textAlign: TextAlign.center, style: SnapType.caption.copyWith(color: SnapColors.of(context).label))),
                if (!quiet) const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SnapScale.clamp(
                    context,
                    1.15,
                    Text(center, key: const Key('fast-center'), textAlign: TextAlign.center, style: SnapType.displayTimer),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _SmoothArc extends StatefulWidget {
  const _SmoothArc({required this.hours, required this.stages, required this.finish, required this.eating, required this.arc, required this.child});

  final double hours;
  final List<Stage> stages;
  final DialFinish finish;
  final bool eating;
  final Color arc;
  final Widget child;

  @override
  State<_SmoothArc> createState() => _SmoothArcState();
}

class _SmoothArcState extends State<_SmoothArc> {
  late double from = widget.hours;

  @override
  void didUpdateWidget(_SmoothArc oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hours != widget.hours) from = oldWidget.hours;
  }

  @override
  Widget build(BuildContext context) {
    if (HapticsService.reduceMotionOf(context)) {
      return CustomPaint(
        painter: _DialPainter(hours: widget.hours, stages: widget.stages, finish: widget.finish, eating: widget.eating, arc: widget.arc, disc: SnapColors.of(context).card),
        child: widget.child,
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: from, end: widget.hours),
      duration: const Duration(milliseconds: 640),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => CustomPaint(
        painter: _DialPainter(hours: value, stages: widget.stages, finish: widget.finish, eating: widget.eating, arc: widget.arc, disc: SnapColors.of(context).card),
        child: child,
      ),
      child: widget.child,
    );
  }
}

String stageDialLabel({required double hours, required bool gentle, required bool faith, required bool cap, required bool eating}) {
  if (gentle || faith) return eating ? 'Eating' : 'Fasting';
  final stage = FastingEngine.stageAt(eating ? 0 : hours);
  if (!RhythmRules.stageVisible(stage, gentle: false, cap: cap, faith: false)) return 'Fasting';
  return '${eating ? 'Eating' : 'Fasting'}, ${stage.label} stage';
}

class _DialPainter extends CustomPainter {
  _DialPainter({required this.hours, required this.stages, required this.finish, required this.eating, required this.arc, required this.disc});

  final double hours;
  final List<Stage> stages;
  final DialFinish finish;
  final bool eating;
  final Color arc;
  final Color disc;

  static int spanOf(Stage stage) => switch (stage) {
        Stage.fed => 4,
        Stage.early => 8,
        Stage.fatBurn => 6,
        Stage.ketosis => 6,
        Stage.autophagy => 6,
      };

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 16;
    final discRadius = radius - 14;
    final well = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.alphaBlend(arc.withValues(alpha: 0.18), disc), disc],
      ).createShader(Rect.fromCircle(center: center, radius: discRadius));
    canvas.drawCircle(center, discRadius, well);
    final whisper = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = arc.withValues(alpha: 0.28);
    canvas.drawArc(Rect.fromCircle(center: center + const Offset(-8, 10), radius: discRadius * 0.52), -0.7, 1.9, false, whisper);
    whisper.color = arc.withValues(alpha: 0.14);
    canvas.drawArc(Rect.fromCircle(center: center + const Offset(12, -6), radius: discRadius * 0.3), 0.3, 1.5, false, whisper);
    final total = stages.fold<int>(0, (sum, stage) => sum + spanOf(stage));
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = eating ? 10 : 16
      ..strokeCap = StrokeCap.round
      ..color = eating ? arc.withValues(alpha: 0.28) : Color(finish.track);
    final lit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..color = arc;
    final rect = Rect.fromCircle(center: center, radius: radius);
    if (eating) {
      canvas.drawArc(rect, 0, math.pi * 2, false, track);
      canvas.drawCircle(center, radius - 22, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = arc.withValues(alpha: 0.18));
      return;
    }
    var cursor = -math.pi / 2;
    final gap = stages.length <= 1 ? 0.0 : 0.08;
    final progressHours = hours.clamp(0, total.toDouble());
    var consumed = 0.0;
    for (final stage in stages) {
      final sweep = (spanOf(stage) / total) * math.pi * 2;
      final paintSweep = math.max(0.0, sweep - gap);
      canvas.drawArc(rect, cursor, paintSweep, false, track);
      final room = spanOf(stage).toDouble();
      final fill = ((progressHours - consumed) / room).clamp(0.0, 1.0);
      if (fill > 0) canvas.drawArc(rect, cursor, paintSweep * fill, false, lit);
      consumed += room;
      cursor += sweep;
    }
    final angle = -math.pi / 2 + (total == 0 ? 0 : (progressHours / total) * math.pi * 2);
    final bead = Offset(center.dx + math.cos(angle) * radius, center.dy + math.sin(angle) * radius);
    canvas.drawCircle(bead, 12, Paint()..color = arc.withValues(alpha: 0.22));
    canvas.drawCircle(bead, 7, Paint()..color = arc);
    canvas.drawCircle(bead + const Offset(-1.6, -1.6), 2.1, Paint()..color = SnapTokens.text.withValues(alpha: 0.85));
  }

  @override
  bool shouldRepaint(_DialPainter oldDelegate) => oldDelegate.hours != hours || oldDelegate.finish != finish || oldDelegate.stages != stages || oldDelegate.eating != eating || oldDelegate.arc != arc || oldDelegate.disc != disc;
}

Color stageHue(Stage stage, {required bool dark}) {
  if (dark) {
    return switch (stage) {
      Stage.fed => const Color(0xFF3CB4E8),
      Stage.early => const Color(0xFF7EC8E3),
      Stage.fatBurn => const Color(0xFF1FBF86),
      Stage.ketosis => const Color(0xFFE0A84A),
      Stage.autophagy => const Color(0xFFC5C8F5),
    };
  }
  return switch (stage) {
    Stage.fed => const Color(0xFF0C6E93),
    Stage.early => const Color(0xFF2F7A78),
    Stage.fatBurn => const Color(0xFF0E7A56),
    Stage.ketosis => const Color(0xFF8A5A10),
    Stage.autophagy => const Color(0xFF4B4F9C),
  };
}
