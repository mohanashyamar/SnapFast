import 'dart:async';
import 'dart:io';

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../domain/pebbles.dart';
import '../platform/haptics.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import 'chrome.dart';

/// Locked pebbles stay on the pause slate. Earned pebbles take the palette accent.
class PebbleArt {
  const PebbleArt._();

  static const locked = SnapTokens.pause;

  static Color fill({required bool earned, required Color accent}) => earned ? accent : locked;

  static IconData icon(String id) => switch (id) {
        'first_fast' => FLucideIcons.sun,
        'first_plate' => FLucideIcons.utensils,
        'three_days' => FLucideIcons.sparkles,
        'rhythm_week' => FLucideIcons.calendar,
        'water_7' => FLucideIcons.droplet,
        'meals_10' => FLucideIcons.camera,
        'rested_well' => FLucideIcons.moon,
        'came_back' => FLucideIcons.footprints,
        'plan_kept' => FLucideIcons.check,
        'steady_month' => FLucideIcons.leaf,
        'reflected' => FLucideIcons.bookOpen,
        'gentle_stretch' => FLucideIcons.heart,
        'circle_friend' => FLucideIcons.users,
        _ => FLucideIcons.infinity,
      };
}

class PebbleBadge extends StatelessWidget {
  const PebbleBadge({super.key, required this.pebble, required this.earned, this.size = 64});

  final Pebble pebble;
  final bool earned;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    final fill = PebbleArt.fill(earned: earned, accent: palette.fasting);
    return Semantics(
      label: pebble.spoken(calm: false, earned: earned),
      image: true,
      excludeSemantics: true,
      child: SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StonePainter(seed: pebble.id.hashCode, fill: fill, highlight: colors.litEdge),
        child: Center(
          child: Icon(
            PebbleArt.icon(pebble.id),
            size: size * 0.36,
            color: earned ? palette.ink : colors.text,
          ),
        ),
      ),
      ),
    );
  }
}

class _StonePainter extends CustomPainter {
  const _StonePainter({required this.seed, required this.fill, required this.highlight});

  final int seed;
  final Color fill;
  final Color highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _stone(size, seed);
    canvas.drawPath(path, Paint()..color = fill);
    canvas.save();
    canvas.clipPath(path);
    final gleam = Paint()
      ..color = highlight.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width * 0.42, size.height * 0.32), width: size.width * 0.46, height: size.height * 0.28),
      gleam,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StonePainter oldDelegate) => oldDelegate.fill != fill || oldDelegate.seed != seed || oldDelegate.highlight != highlight;
}

Path _stone(Size size, int seed) {
  final wobble = ((seed.abs() % 7) - 3) / 80;
  final w = size.width;
  final h = size.height;
  return Path()
    ..moveTo(w * (0.50 + wobble), h * 0.08)
    ..cubicTo(w * (0.78 + wobble), h * 0.02, w * 0.96, h * 0.28, w * 0.92, h * 0.58)
    ..cubicTo(w * 0.88, h * 0.86, w * 0.62, h * 0.98, w * 0.38, h * 0.92)
    ..cubicTo(w * 0.08, h * 0.84, w * 0.02, h * 0.48, w * 0.16, h * 0.22)
    ..cubicTo(w * 0.24, h * 0.08, w * 0.36, h * 0.04, w * (0.50 + wobble), h * 0.08)
    ..close();
}

/// Rises 24 dp on the reveal spring. Reduced motion fades, with no rise.
class PebbleRise extends StatefulWidget {
  const PebbleRise({super.key, required this.child});

  final Widget child;

  @override
  State<PebbleRise> createState() => _PebbleRiseState();
}

class _PebbleRiseState extends State<PebbleRise> with SingleTickerProviderStateMixin {
  late final AnimationController _rise;

  @override
  void initState() {
    super.initState();
    _rise = AnimationController.unbounded(vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  void _play() {
    if (!mounted) return;
    if (SnapMotion.debugReduce == true) {
      _rise.value = 1;
      return;
    }
    if (SnapMotion.reduced(context)) {
      _rise.animateTo(1, duration: const Duration(milliseconds: 400), curve: SnapMotion.enter);
      return;
    }
    _rise.animateWith(SpringSimulation(SnapMotion.reveal, 0, 1, 0));
  }

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _rise,
      builder: (context, child) {
        final t = _rise.value.clamp(0.0, 1.2);
        final shown = t.clamp(0.0, 1.0);
        final rise = SnapMotion.reduced(context) ? 0.0 : (1 - shown) * 24;
        return Opacity(
          opacity: shown,
          child: Transform.translate(
            offset: Offset(0, rise),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: SnapPalette.of(context).fasting.withValues(alpha: (1 - shown) * 0.4), blurRadius: 28),
                ],
              ),
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class BadgeShelf extends StatelessWidget {
  const BadgeShelf({super.key, required this.earned, required this.calm, required this.haptics});

  final Set<String> earned;
  final bool calm;
  final bool haptics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = SnapSpace.s3;
        final tile = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final pebble in PebbleBook.all)
              SizedBox(
                width: tile,
                child: _PebbleTile(
                  pebble: pebble,
                  earned: earned.contains(pebble.id),
                  calm: calm,
                  haptics: haptics,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PebbleTile extends StatelessWidget {
  const _PebbleTile({required this.pebble, required this.earned, required this.calm, required this.haptics});

  final Pebble pebble;
  final bool earned;
  final bool calm;
  final bool haptics;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final title = calm ? pebble.gentle : pebble.title;
    return Semantics(
      button: true,
      label: pebble.spoken(calm: calm, earned: earned),
      excludeSemantics: true,
      child: SnapPress(
        child: TapTarget(
          key: Key('pebble-${pebble.id}'),
          onTap: () {
            unawaited(SnapHaptics.selection(context, enabled: haptics));
            unawaited(showSnapSheet<void>(
              context: context,
              title: title,
              hugContent: true,
              child: _PebbleNote(pebble: pebble, earned: earned, calm: calm),
            ));
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: SnapSpace.s2),
            child: Column(
              children: [
                PebbleBadge(pebble: pebble, earned: earned),
                const SizedBox(height: SnapSpace.s2),
                Text(title, textAlign: TextAlign.center, style: SnapType.body.copyWith(color: earned ? colors.text : colors.label)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PebbleNote extends StatelessWidget {
  const _PebbleNote({required this.pebble, required this.earned, required this.calm});

  final Pebble pebble;
  final bool earned;
  final bool calm;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final line = calm ? (earned ? pebble.gentle : pebble.waiting) : (earned ? pebble.line : pebble.waiting);
    return Padding(
      padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapSpace.s4),
      child: Column(
        children: [
          PebbleBadge(pebble: pebble, earned: earned, size: 88),
          const SizedBox(height: SnapSpace.s3),
          Text(line, textAlign: TextAlign.center, style: SnapType.body.copyWith(color: colors.text)),
        ],
      ),
    );
  }
}

class PebbleUnlock {
  const PebbleUnlock._();

  static Future<void> show(BuildContext context, Pebble pebble, {required bool calm, required bool enabled}) async {
    await SnapHaptics.success(context, enabled: enabled);
    if (!context.mounted) return;
    final line = pebble.spoken(calm: calm, earned: true);
    await showSnapSheet<void>(
      context: context,
      title: calm ? pebble.gentle : pebble.title,
      hugContent: true,
      child: Semantics(
        liveRegion: true,
        label: line,
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s3, SnapSpace.s4, SnapSpace.s4),
          child: Column(
            children: [
              PebbleRise(child: PebbleBadge(pebble: pebble, earned: true, size: 96)),
              const SizedBox(height: SnapSpace.s3),
              Text(calm ? pebble.gentle : pebble.line, textAlign: TextAlign.center, style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Production shows one pebble when Progress opens. Tests keep the shelf still.
bool pebbleRevealInTests() => Platform.environment['FLUTTER_TEST'] == 'true';
