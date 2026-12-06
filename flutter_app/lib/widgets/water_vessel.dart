import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import 'chrome.dart';

class WaterVessel extends StatefulWidget {
  const WaterVessel({super.key, required this.fill, required this.label, required this.goalMet, required this.animate, required this.onAdd250, required this.onAdd500});

  final double fill;
  final String label;
  final bool goalMet;
  final bool animate;
  final VoidCallback onAdd250;
  final VoidCallback onAdd500;

  @override
  State<WaterVessel> createState() => _WaterVesselState();
}

class _WaterVesselState extends State<WaterVessel> with SingleTickerProviderStateMixin {
  late final AnimationController _slosh = AnimationController.unbounded(vsync: this);
  AnimationController? _shimmer;

  @override
  void initState() {
    super.initState();
    _slosh.value = 0;
    if (widget.goalMet) _armShimmer();
  }

  @override
  void didUpdateWidget(WaterVessel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.goalMet && !oldWidget.goalMet) _armShimmer();
  }

  void _armShimmer() {
    if (!widget.animate) return;
    _shimmer?.dispose();
    _shimmer = AnimationController(vsync: this, duration: SnapMotion.long)..forward();
  }

  void _kick() {
    if (!widget.animate) return;
    _slosh.value = 0;
    _slosh.animateWith(SpringSimulation(SnapMotion.slosh, 0, 1, 6));
  }

  @override
  void dispose() {
    _slosh.dispose();
    _shimmer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final calm = waterCopyIsCalm(widget.label);
    final colors = SnapColors.of(context);
    final wave = SnapPalette.of(context).meal;
    final ink = widget.fill >= 0.45 ? (wave.computeLuminance() > 0.45 ? const Color(0xFF102018) : const Color(0xFFF4F7F8)) : colors.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: calm ? (widget.goalMet ? 'Water goal met' : 'Water') : 'Water, ${widget.label}',
          hint: calm ? 'Tap to add a glass. Press and hold to add more.' : 'Tap to add 250 milliliters. Press and hold to add 500 milliliters.',
          excludeSemantics: true,
          child: GestureDetector(
            key: const Key('water-250'),
            onTap: () {
              _kick();
              widget.onAdd250();
            },
            onLongPress: () {
              _kick();
              widget.onAdd500();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: AnimatedBuilder(
                animation: Listenable.merge([_slosh, ?_shimmer]),
                builder: (context, _) {
                  return CustomPaint(
                    painter: _WavePainter(
                      fill: widget.fill,
                      slosh: _slosh.value,
                      shimmer: _shimmer?.value ?? 0,
                      goalMet: widget.goalMet,
                      recess: colors.recess,
                      wave: wave,
                      ink: ink,
                      edge: colors.litEdge,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Text(widget.label, style: SnapType.figures(SnapType.body.copyWith(color: ink))),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _chip(calm ? 'Sip' : '+250', () {
              _kick();
              widget.onAdd250();
            }),
            const SizedBox(width: 8),
            _chip(calm ? 'Glass' : '+500', () {
              _kick();
              widget.onAdd500();
            }),
          ],
        ),
      ],
    );
  }

  Widget _chip(String label, VoidCallback onTap) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: TapTarget(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: SnapColors.of(context).recess,
              borderRadius: BorderRadius.circular(SnapRadius.pill),
              border: Border.all(color: SnapColors.of(context).hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(label, textAlign: TextAlign.center, style: SnapType.figures(SnapType.caption.copyWith(color: SnapColors.of(context).text))),
            ),
          ),
        ),
      ),
    );
  }
}

bool waterCopyIsCalm(String label) => !RegExp(r'\d').hasMatch(label);

class _WavePainter extends CustomPainter {
  _WavePainter({required this.fill, required this.slosh, required this.shimmer, required this.goalMet, required this.recess, required this.wave, required this.ink, required this.edge});

  final double fill;
  final double slosh;
  final double shimmer;
  final bool goalMet;
  final Color recess;
  final Color wave;
  final Color ink;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16));
    canvas.drawRRect(rrect, Paint()..color = recess);
    canvas.save();
    canvas.clipRRect(rrect);
    final level = size.height * (1 - fill.clamp(0, 1));
    final amp = 3 + 4 * (1 - slosh.clamp(0, 1));
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x++) {
      final y = level + math.sin((x / 18) + slosh * 6) * amp + math.sin((x / 9) + slosh * 3) * amp * 0.35;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = wave.withValues(alpha: 0.85));
    if (goalMet && shimmer > 0) {
      canvas.drawRRect(
        rrect,
        Paint()..color = ink.withValues(alpha: (1 - (shimmer - 0.5).abs() * 2).clamp(0, 0.35)),
      );
    }
    canvas.restore();
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = edge,
    );
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) => oldDelegate.fill != fill || oldDelegate.slosh != slosh || oldDelegate.shimmer != shimmer || oldDelegate.wave != wave || oldDelegate.recess != recess;
}
