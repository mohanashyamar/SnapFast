import 'package:flutter/widgets.dart';

import '../domain/fasting.dart';
import '../domain/steady_days.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import 'day_glyph.dart';

/// The kept-day total. Gentle mode draws the week as shapes and hides digits.
class SteadyDaysStrip extends StatelessWidget {
  const SteadyDaysStrip({
    super.key,
    required this.total,
    required this.week,
    required this.numbers,
    required this.restCovered,
  });

  final int total;
  final List<DayMark> week;
  final bool numbers;
  final bool restCovered;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final label = [
      numbers ? '${SteadyCopy.title}. $total.' : SteadyCopy.shapes,
      if (restCovered) SteadyCopy.rest,
    ].join(' ');
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(SteadyCopy.title, style: SnapType.label.copyWith(color: colors.label)),
          const SizedBox(height: SnapSpace.s2),
          SizedBox(
            height: 48,
            child: numbers
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: KeyedSubtree(
                      key: const Key('streak-count'),
                      child: AnimatedSwitcher(
                        duration: SnapMotion.span(context, SnapMotion.short),
                        switchInCurve: SnapMotion.enter,
                        switchOutCurve: SnapMotion.exit,
                        child: Text(
                          '$total',
                          key: ValueKey<int>(total),
                          style: SnapType.figures(SnapType.sectionTitle.copyWith(color: colors.text)),
                        ),
                      ),
                    ),
                  )
                : Align(alignment: Alignment.centerLeft, child: _week()),
          ),
          if (numbers && week.isNotEmpty) ...[
            const SizedBox(height: SnapSpace.s2),
            _week(),
          ],
          if (restCovered) ...[
            const SizedBox(height: SnapSpace.s1),
            Text(SteadyCopy.rest, style: SnapType.caption.copyWith(color: colors.label)),
          ],
        ],
      ),
    );
  }

  Widget _week() {
    return Row(
      children: [
        for (final mark in week)
          Padding(
            padding: const EdgeInsets.only(right: SnapSpace.s2),
            child: DayGlyph(mark: mark, size: 18),
          ),
      ],
    );
  }
}
