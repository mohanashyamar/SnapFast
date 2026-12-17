import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../domain/fasting.dart';
import '../domain/rhythm.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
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
    final radius = size.shortestSide * (0.55 + 0.08 * t);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.42 + 0.1 * t), color.withValues(alpha: 0)],
        stops: const [0.15, 1],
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
                  AnimatedSwitcher(
                    duration: SnapMotion.span(context, SnapMotion.medium),
                    switchInCurve: SnapMotion.enter,
                    switchOutCurve: SnapMotion.exit,
                    child: FittedBox(
                      key: ValueKey<String>(headline),
                      fit: BoxFit.scaleDown,
                      child: Text(headline, textAlign: TextAlign.center, style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
                    ),
                  ),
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

  _DialPainter _dialPainter(BuildContext context, double hours) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    // Obsidian follows the active palette. An earned finish may still tint the bead.
    final earned = widget.finish.id != 'obsidian';
    final accent = earned ? Color(widget.finish.bead) : palette.fasting;
    final progress = widget.eating ? widget.arc : accent;
    final bead = widget.eating ? widget.arc : accent;
    final track = Color.alphaBlend(
      progress.withValues(alpha: colors.dark ? 0.40 : 0.52),
      colors.dark ? colors.card : const Color(0xFFFFFFFF),
    );
    return _DialPainter(
      hours: hours,
      stages: widget.stages,
      finish: widget.finish,
      eating: widget.eating,
      arc: progress,
      bead: bead,
      disc: colors.card,
      track: track,
      marker: colors.dark ? colors.label : const Color(0xFF1C2430),
    );
  }

  @override
  void didUpdateWidget(_SmoothArc oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hours != widget.hours) from = oldWidget.hours;
  }

  @override
  Widget build(BuildContext context) {
    if (SnapMotion.reduced(context)) {
      return CustomPaint(
        painter: _dialPainter(context, widget.hours),
        child: widget.child,
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: from, end: widget.hours),
      duration: SnapMotion.long,
      curve: SnapMotion.hero,
      builder: (context, value, child) => CustomPaint(
        painter: _dialPainter(context, value),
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
  _DialPainter({required this.hours, required this.stages, required this.finish, required this.eating, required this.arc, required this.bead, required this.disc, required this.track, required this.marker});

  final double hours;
  final List<Stage> stages;
  final DialFinish finish;
  final bool eating;
  final Color arc;
  final Color bead;
  final Color disc;
  final Color track;
  final Color marker;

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
    final radius = size.shortestSide / 2 - 18;
    final well = radius - 18;
    canvas.drawCircle(
      center,
      well,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.alphaBlend(bead.withValues(alpha: 0.62), disc),
            Color.alphaBlend(bead.withValues(alpha: 0.28), disc),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: well)),
    );
    canvas.drawCircle(center, well * 0.72, Paint()..color = bead.withValues(alpha: 0.16));
    canvas.drawCircle(
      center,
      radius + 12,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..color = arc.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    final total = stages.fold<int>(0, (sum, stage) => sum + spanOf(stage));
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round
      ..color = track;
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..strokeCap = StrokeCap.round
      ..color = arc.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    final lit = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(arc, const Color(0xFFFFFFFF), 0.42)!, arc, Color.lerp(arc, const Color(0xFF000000), 0.18)!],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);
    if (eating || total == 0) return;
    final progressHours = hours.clamp(0, total.toDouble());
    final sweep = (progressHours / total) * math.pi * 2;
    if (sweep > 0) {
      canvas.drawArc(rect, -math.pi / 2, sweep, false, glow);
      canvas.drawArc(rect, -math.pi / 2, sweep, false, lit);
    }
    var cursor = -math.pi / 2;
    for (final stage in stages) {
      final spot = Offset(center.dx + math.cos(cursor) * radius, center.dy + math.sin(cursor) * radius);
      canvas.drawCircle(spot, 5, Paint()..color = disc);
      canvas.drawCircle(
        spot,
        5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = marker.withValues(alpha: 0.55),
      );
      canvas.drawCircle(spot, 2.2, Paint()..color = marker);
      cursor += (spanOf(stage) / total) * math.pi * 2;
    }
    final angle = -math.pi / 2 + sweep;
    final beadSpot = Offset(center.dx + math.cos(angle) * radius, center.dy + math.sin(angle) * radius);
    canvas.drawCircle(beadSpot, 11, Paint()..color = bead.withValues(alpha: 0.22));
    canvas.drawCircle(beadSpot, 6.5, Paint()..color = bead);
    canvas.drawCircle(beadSpot + const Offset(-1.6, -1.6), 2.1, Paint()..color = SnapTokens.text.withValues(alpha: 0.9));
  }

  @override
  bool shouldRepaint(_DialPainter oldDelegate) => oldDelegate.hours != hours || oldDelegate.finish != finish || oldDelegate.stages != stages || oldDelegate.eating != eating || oldDelegate.arc != arc || oldDelegate.bead != bead || oldDelegate.disc != disc || oldDelegate.track != track || oldDelegate.marker != marker;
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
