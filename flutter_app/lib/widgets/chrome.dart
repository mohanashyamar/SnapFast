import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../domain/fasting.dart';
import '../domain/rhythm.dart';
import 'day_glyph.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';

bool snapDark(BuildContext context) => SnapCanvas.darkOf(context);

class SnapScale {
  const SnapScale._();

  static Widget clamp(BuildContext context, double max, Widget child) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: max)),
      child: child,
    );
  }
}

class SnapButton extends StatelessWidget {
  const SnapButton({super.key, required this.label, required this.onPress, this.variant = .primary, this.expand = false});

  final String label;
  final VoidCallback? onPress;
  final FButtonVariant variant;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final raw = constraints.maxWidth;
        var max = raw.isFinite ? raw - 36 : 320.0;
        if (max < 48) max = 48;
        final inner = raw.isFinite ? (raw - 120).clamp(48.0, raw) : 240.0;
        final button = FButton(
          variant: variant,
          mainAxisSize: expand ? .max : .min,
          onPress: onPress,
          child: expand
              ? SizedBox(width: inner, child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, textAlign: TextAlign.center, maxLines: 1)))
              : ConstrainedBox(constraints: BoxConstraints(maxWidth: max), child: Text(label, textAlign: TextAlign.center)),
        );
        if (variant != .primary) return button;
        final palette = SnapPalette.of(context);
        return SnapPress(
          enabled: onPress != null,
          child: _VividPress(
            enabled: onPress != null,
            glow: palette.fasting,
            child: button,
          ),
        );
      },
    );
  }
}

/// Coloured glow and a rounder clip while a primary button is held.
class _VividPress extends StatefulWidget {
  const _VividPress({required this.child, required this.glow, required this.enabled});

  final Widget child;
  final Color glow;
  final bool enabled;

  @override
  State<_VividPress> createState() => _VividPressState();
}

class _VividPressState extends State<_VividPress> {
  var _down = false;

  void _set(bool down) {
    if (!widget.enabled || SnapMotion.reduced(context) || _down == down) return;
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedContainer(
        duration: SnapMotion.span(context, SnapMotion.short),
        curve: SnapMotion.enter,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_down ? 28 : 16),
          boxShadow: [
            BoxShadow(color: widget.glow.withValues(alpha: 0.42), blurRadius: _down ? 8 : 20),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}

/// Soft palette wash behind a hero. Still when motion is reduced.
class HeroWash extends StatefulWidget {
  const HeroWash({super.key, required this.child});

  final Widget child;

  @override
  State<HeroWash> createState() => _HeroWashState();
}

class _HeroWashState extends State<HeroWash> with SingleTickerProviderStateMixin {
  AnimationController? _drift;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = SnapMotion.reduced(context);
    if (reduce) {
      _drift?.dispose();
      _drift = null;
      return;
    }
    _drift ??= AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _drift?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final drift = _drift;
    if (drift == null) {
      return CustomPaint(painter: _WashPainter(fasting: palette.fasting, glow: palette.glow, t: 0.35), child: widget.child);
    }
    return AnimatedBuilder(
      animation: drift,
      builder: (context, child) => CustomPaint(painter: _WashPainter(fasting: palette.fasting, glow: palette.glow, t: drift.value), child: child),
      child: widget.child,
    );
  }
}

class _WashPainter extends CustomPainter {
  const _WashPainter({required this.fasting, required this.glow, required this.t});

  final Color fasting;
  final Color glow;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    // Locked on the ring. The child is centered, so the box center is the dial.
    final c = Offset(size.width / 2, size.height / 2);
    final pulse = 0.94 + 0.06 * t;
    canvas.drawCircle(
      c,
      size.shortestSide * 0.46 * pulse,
      Paint()
        ..color = fasting.withValues(alpha: 0.26)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 36),
    );
    canvas.drawCircle(
      c,
      size.shortestSide * 0.28 * pulse,
      Paint()
        ..color = glow.withValues(alpha: 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
    );
  }

  @override
  bool shouldRepaint(_WashPainter oldDelegate) => oldDelegate.t != t || oldDelegate.fasting != fasting || oldDelegate.glow != glow;
}

/// A quiet palette wash on the page. Strongest at the top, canvas by the fold.
class PageWash extends StatelessWidget {
  const PageWash({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final top = Color.alphaBlend(palette.fasting.withValues(alpha: colors.dark ? 0.12 : 0.16), colors.canvas);
    final mid = Color.alphaBlend(palette.fasting.withValues(alpha: colors.dark ? 0.05 : 0.07), colors.canvas);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, mid, colors.canvas],
          stops: const [0, 0.45, 1],
        ),
      ),
      child: child,
    );
  }
}

class TapTarget extends StatelessWidget {
  const TapTarget({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: child,
      ),
    );
  }
}

class SnapNavRow extends StatelessWidget {
  const SnapNavRow({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: TapTarget(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Icon(icon, size: SnapIcon.row, color: SnapPalette.of(context).fasting),
              const SizedBox(width: SnapSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: SnapType.body),
                    Text(subtitle, style: SnapType.caption.copyWith(color: colors.label)),
                  ],
                ),
              ),
              Icon(FLucideIcons.chevronRight, size: SnapIcon.row, color: colors.label),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class SnapFade extends StatelessWidget {
  const SnapFade({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0x00000000), Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
        stops: [0, 0.06, 0.94, 1],
      ).createShader(bounds),
      child: child,
    );
  }
}

class SnapSheet extends StatelessWidget {
  const SnapSheet({super.key, required this.title, required this.child, this.expand = false, this.side = .btt, this.hugContent = false});

  final String title;
  final Widget child;
  final bool expand;
  final FLayout side;

  /// Sizes the sheet to its column. The tab-bar clearance stays off so a short
  /// sheet does not leave an empty band under the last action.
  final bool hugContent;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final handle = Semantics(
      label: 'Sheet handle',
      child: Center(
        child: Container(
          key: const Key('sheet-handle'),
          width: 36,
          height: 4,
          margin: const EdgeInsets.only(top: SnapSpace.s2),
          decoration: BoxDecoration(color: colors.hairline, borderRadius: BorderRadius.circular(SnapRadius.pill)),
        ),
      ),
    );
    final heading = Padding(
      padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s4),
      child: Align(alignment: Alignment.centerLeft, child: Text(title, style: SnapType.sectionTitle)),
    );
    final body = expand
        ? Column(
            children: [
              handle,
              const SizedBox(height: SnapSpace.s3),
              heading,
              const SizedBox(height: SnapSpace.s3),
              Expanded(child: child),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              handle,
              const SizedBox(height: SnapSpace.s3),
              heading,
              const SizedBox(height: SnapSpace.s3),
              Padding(
                padding: const EdgeInsets.fromLTRB(SnapSpace.s4, 0, SnapSpace.s4, SnapSpace.s4),
                child: child,
              ),
            ],
          );
    final clearance = hugContent ? SnapSpace.s4 : (side == .btt && inset == 0 ? SnapInsets.bottom : inset);
    return MediaQuery.removeViewInsets(
      removeBottom: true,
      context: context,
      child: DecoratedBox(
        key: const Key('sheet-surface'),
        decoration: BoxDecoration(
          color: colors.sheet,
          borderRadius: BorderRadius.vertical(top: side == .btt ? const Radius.circular(SnapRadius.card) : Radius.zero),
        ),
        child: Padding(padding: EdgeInsets.only(bottom: clearance), child: body),
      ),
    );
  }
}

Future<T?> showSnapSheet<T>({
  required BuildContext context,
  required String title,
  required Widget child,
  bool expand = false,
  bool hugContent = false,
  FLayout side = .btt,
}) {
  return showFSheet<T>(
    context: context,
    side: side,
    mainAxisMaxRatio: expand ? 0.92 : null,
    avoidBottomInset: false,
    builder: (sheet) => SnapSheet(title: title, expand: expand, side: side, hugContent: hugContent, child: child),
  );
}

class MicroLabel extends StatelessWidget {
  const MicroLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: SnapType.caption.copyWith(
        color: color ?? SnapColors.of(context).label,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
      ),
    );
  }
}

class HairlineCard extends StatelessWidget {
  const HairlineCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.wash, this.soft = false});

  final Widget child;
  final EdgeInsets padding;
  final Color? wash;

  /// Neutral lift for a quieter card. The default glow stays on the palette, and neither shadow is offset.
  final bool soft;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final tint = palette.fasting.withValues(alpha: colors.dark ? 0.18 : 0.10);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(SnapRadius.card),
        boxShadow: [
          BoxShadow(
            color: soft ? colors.lift : palette.fasting.withValues(alpha: colors.dark ? 0.34 : 0.20),
            blurRadius: soft ? 16 : 28,
            spreadRadius: soft ? -8 : 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(SnapRadius.card),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [tint, wash ?? const Color(0x00000000)],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 3,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [palette.glow, palette.fasting, palette.depth]),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class RecessedBox extends StatelessWidget {
  const RecessedBox({super.key, required this.child, this.padding = const EdgeInsets.all(12)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.recess,
        borderRadius: BorderRadius.circular(SnapRadius.recess),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.label, required this.selected, required this.onPress, this.enabled = true});

  final String label;
  final bool selected;
  final VoidCallback? onPress;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    final on = selected && enabled;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final pill = 32.0 * (scale < 1 ? 1 : scale);
    final slack = pill >= 48 ? 0.0 : (48 - pill) / 2;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: TapTarget(
        onTap: enabled ? onPress : null,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: slack),
          child: AnimatedContainer(
            duration: SnapMotion.span(context, SnapMotion.short),
            height: pill,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: on ? palette.fasting : colors.card,
              borderRadius: BorderRadius.circular(SnapRadius.pill),
              border: Border.all(color: on ? palette.fasting : colors.label.withValues(alpha: colors.dark ? 0.7 : 0.45), width: on ? 1 : 1.5),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: TextStyle(
                  color: !enabled ? SnapTokens.pause : (on ? palette.ink : colors.text),
                  fontSize: SnapType.label.fontSize,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Meter extends StatelessWidget {
  const Meter({super.key, required this.label, required this.value, required this.color, this.detail});

  final String label;
  final double value;
  final Color color;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: SnapType.caption.copyWith(color: colors.text))),
              if (detail != null) Text(detail!, style: SnapType.figures(SnapType.caption.copyWith(color: colors.label))),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 6,
              child: Stack(
                children: [
                  ColoredBox(color: colors.sheet, child: const SizedBox.expand()),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: value.clamp(0, 1)),
                    duration: SnapMotion.span(context, SnapMotion.medium),
                    curve: SnapMotion.hero,
                    builder: (context, t, _) => FractionallySizedBox(
                      widthFactor: t,
                      child: ColoredBox(color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StageTrack extends StatelessWidget {
  const StageTrack({super.key, required this.elapsed, required this.hideNumbers, this.gentle = false, this.cap = false, this.faith = false});

  final double elapsed;
  final bool hideNumbers;
  final bool gentle;
  final bool cap;
  final bool faith;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    final stages = [for (final stage in Stage.values) if (RhythmRules.stageVisible(stage, gentle: gentle, cap: cap, faith: faith)) stage];
    if (stages.isEmpty) return const SizedBox.shrink();
    final current = FastingEngine.stageAt(elapsed);
    final shown = stages.contains(current) ? current : stages.lastWhere((stage) => stage.fromHours <= elapsed, orElse: () => stages.first);
    final names = stages.map((stage) => stage.label).join(', ');
    return Semantics(
      label: hideNumbers ? 'Stages: $names' : 'Stages: $names. Now ${shown.label}.',
      child: Column(
        key: const Key('stage-track'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 48,
            child: CustomPaint(
              painter: _ShorePainter(
                ink: palette.fasting,
                slate: SnapTokens.pause,
                progress: stages.isEmpty ? 0 : (stages.indexOf(shown) + 0.5) / stages.length,
              ),
              child: Row(
                children: [
                  for (final stage in stages)
                    Expanded(child: Center(child: _ShoreBead(reached: stage.fromHours <= elapsed, here: stage == shown, ink: palette.fasting, paper: colors.canvas))),
                ],
              ),
            ),
          ),
          const SizedBox(height: SnapSpace.s1),
          Row(
            children: [
              for (final stage in stages)
                Expanded(
                  child: Text(
                    hideNumbers ? stage.mark : '${stage.fromHours}',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SnapType.figures(SnapType.caption.copyWith(color: stage == shown ? palette.fasting : (stage.fromHours <= elapsed ? colors.text : SnapTokens.pause))),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShoreBead extends StatelessWidget {
  const _ShoreBead({required this.reached, required this.here, required this.ink, required this.paper});

  final bool reached;
  final bool here;
  final Color ink;
  final Color paper;

  @override
  Widget build(BuildContext context) {
    final color = reached ? ink : SnapTokens.pause;
    final size = here ? 16.0 : 10.0;
    final bead = AnimatedContainer(
      duration: SnapMotion.span(context, SnapMotion.medium),
      curve: SnapMotion.standard,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: reached ? color : paper,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: reached ? 0 : 2),
      ),
    );
    if (!here || SnapMotion.reduced(context)) return bead;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.86, end: 1),
      duration: SnapMotion.medium,
      curve: SnapMotion.enter,
      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
      child: bead,
    );
  }
}

class _ShorePainter extends CustomPainter {
  const _ShorePainter({required this.ink, required this.slate, required this.progress});

  final Color ink;
  final Color slate;
  final double progress;

  Path _curve(Size size) {
    final y = size.height / 2;
    return Path()
      ..moveTo(8, y + 4)
      ..quadraticBezierTo(size.width * 0.5, y - 8, size.width - 8, y + 4);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _curve(size);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, stroke..color = slate);
    final metric = path.computeMetrics().first;
    final walked = metric.extractPath(0, metric.length * progress.clamp(0, 1));
    canvas.drawPath(walked, stroke..color = ink);
  }

  @override
  bool shouldRepaint(_ShorePainter oldDelegate) => oldDelegate.ink != ink || oldDelegate.slate != slate || oldDelegate.progress != progress;
}

class SnapToast extends StatelessWidget {
  const SnapToast({super.key, required this.message, this.onUndo});

  final String message;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    return Semantics(
      liveRegion: true,
      child: Align(
        alignment: Alignment.centerLeft,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color.alphaBlend(palette.fasting.withValues(alpha: colors.dark ? 0.28 : 0.16), colors.card),
            borderRadius: BorderRadius.circular(SnapRadius.pill),
            border: Border.all(color: palette.fasting.withValues(alpha: 0.55)),
          ),
          child: Padding(
            padding: EdgeInsets.only(left: 14, right: onUndo == null ? 14 : 4, top: 4, bottom: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(message, style: SnapType.body.copyWith(color: colors.text))),
                if (onUndo != null)
                  TapTarget(
                    onTap: onUndo,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('Undo', style: SnapType.body.copyWith(color: palette.fasting, fontWeight: FontWeight.w600)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HeatStrip extends StatelessWidget {
  const HeatStrip({super.key, required this.marks, this.hideCounts = false, this.days = const [], this.mended = const {}, this.onDay});

  final List<DayMark> marks;
  final bool hideCounts;
  final List<DateTime> days;
  final Set<int> mended;
  final void Function(int index)? onDay;

  static const calmSummary = 'Filled stones kept a rhythm. A bar is a rest day. An open circle is a missed day.';

  static String counted(int n, String singular, String plural) => n == 1 ? '1 $singular' : '$n $plural';

  static String summary(List<DayMark> marks, {required bool hideCounts}) {
    if (hideCounts) {
      final kept = marks.any((mark) => mark == DayMark.good);
      final missed = marks.any((mark) => mark == DayMark.miss);
      if (!kept && !missed) return 'A quiet stretch.';
      return calmSummary;
    }
    final good = marks.where((mark) => mark == DayMark.good).length;
    final rest = marks.where((mark) => mark == DayMark.pause).length;
    final missed = marks.where((mark) => mark == DayMark.miss).length;
    final empty = marks.where((mark) => mark == DayMark.empty).length;
    final upcoming = marks.where((mark) => mark == DayMark.upcoming).length;
    final parts = <String>[
      '${counted(good, 'day', 'days')} with rhythm',
      counted(rest, 'rest day', 'rest days'),
      counted(missed, 'missed day', 'missed days'),
      if (empty > 0) '${counted(empty, 'day', 'days')} with no log',
      if (upcoming > 0) counted(upcoming, 'upcoming day', 'upcoming days'),
    ];
    return '${parts.join('. ')}.';
  }

  static Color colorOf(DayMark mark) => switch (mark) {
        DayMark.good => SnapTokens.fasting,
        DayMark.pause || DayMark.miss => SnapTokens.pause,
        DayMark.empty || DayMark.upcoming => SnapTokens.label,
      };

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final grid = marks.length > 7;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: summary(marks, hideCounts: hideCounts),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cell = grid ? (constraints.maxWidth / 7) : null;
          final tiles = [
            for (var i = 0; i < marks.length; i++)
              _cell(
                context,
                i,
                palette,
                letters,
                width: cell,
              ),
          ];
          if (grid) {
            return Wrap(key: const Key('heat-strip'), children: tiles);
          }
          return Row(key: const Key('heat-strip'), children: [for (final tile in tiles) Expanded(child: tile)]);
        },
      ),
    );
  }

  Widget _cell(BuildContext context, int i, SnapPalette palette, List<String> letters, {double? width}) {
    final day = i < days.length ? days[i] : null;
    final mendedDay = day != null && mended.contains(day.year * 10000 + day.month * 100 + day.day);
    final mark = marks[i];
    final letter = day == null ? '' : letters[day.weekday - 1];
    final now = DateTime.now();
    final today = day != null && day.year == now.year && day.month == now.month && day.day == now.day;
    return GestureDetector(
      onTap: onDay == null ? null : () => onDay!(i),
      child: SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (day != null && marks.length <= 7)
              Text(letter, maxLines: 1, style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
            Semantics(
              label: DayGlyph.label(mark, today: today),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 2),
                child: DecoratedBox(
                  decoration: mendedDay
                      ? BoxDecoration(shape: BoxShape.circle, border: Border.all(color: palette.fasting, width: 1.5))
                      : const BoxDecoration(),
                  child: DayGlyph(key: Key('heat-$i'), mark: mark, today: today, size: 18),
                ),
              ),
            ),
            if (day != null && !hideCounts)
              Text('${day.day}', maxLines: 1, style: SnapType.figures(SnapType.caption.copyWith(color: SnapColors.of(context).label))),
          ],
        ),
      ),
    );
  }
}
