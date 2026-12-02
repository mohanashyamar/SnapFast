import 'package:flutter/widgets.dart';

import '../domain/fasting.dart';
import '../domain/rhythm.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';

bool snapDark(BuildContext context) => SnapCanvas.darkOf(context);

class MicroLabel extends StatelessWidget {
  const MicroLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: SnapType.micro.copyWith(color: color ?? SnapColors.of(context).label),
    );
  }
}

class HairlineCard extends StatelessWidget {
  const HairlineCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.hairline),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(color: colors.litEdge, child: const SizedBox(height: 1)),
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
        borderRadius: BorderRadius.circular(16),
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
    return GestureDetector(
      onTap: enabled ? onPress : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: on ? palette.fasting : colors.sheet,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: on ? palette.fasting : colors.hairline),
        ),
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
              Expanded(child: Text(label, style: TextStyle(color: colors.text, fontSize: 13))),
              if (detail != null)
                Text(detail!, style: TextStyle(color: colors.label, fontSize: 12, fontFeatures: const [FontFeature.tabularFigures()])),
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
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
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
    return Column(
      key: const Key('stage-track'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final stage in stages)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        height: 4,
                        decoration: BoxDecoration(
                          color: stage.fromHours <= elapsed ? palette.fasting : colors.hairline,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hideNumbers ? stage.label : '${stage.fromHours}',
                        style: TextStyle(
                          color: stage == current ? palette.fasting : colors.label,
                          fontSize: 10,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class HeatStrip extends StatelessWidget {
  const HeatStrip({super.key, required this.marks});

  final List<DayMark> marks;

  static Color colorOf(DayMark mark) => switch (mark) {
        DayMark.good => SnapTokens.fasting,
        DayMark.pause || DayMark.miss => SnapTokens.pause,
      };

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    return Row(
      key: const Key('heat-strip'),
      children: [
        for (var i = 0; i < marks.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Container(
                key: Key('heat-$i'),
                height: 18,
                decoration: BoxDecoration(
                  color: marks[i] == DayMark.good ? palette.fasting : colorOf(marks[i]),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
