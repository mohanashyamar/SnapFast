import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/db.dart';
import '../domain/body_log.dart';
import '../domain/trend.dart';
import '../domain/day.dart';
import '../domain/fasting.dart';
import '../domain/feel_insight.dart';
import '../domain/rhythm_plan.dart';
import '../domain/rhythm_share.dart';
import '../domain/week_insight.dart';
import '../domain/week_stats.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/check_in_banner.dart';
import '../widgets/chrome.dart';
import '../widgets/weight_log_sheet.dart';
import 'rhythm_card.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key, this.now});

  final DateTime? now;

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  var want30 = false;
  var metric = 0;
  String? _tip;

  @override
  Widget build(BuildContext context) {
    final premium = ref.watch(settingsProvider.select((s) => s.premium));
    final gentle = ref.watch(settingsProvider.select((s) => s.gentle));
    final faith = ref.watch(settingsProvider.select((s) => s.faith));
    final fasting = ref.watch(settingsProvider.select((s) => s.fasting));
    final repaired = ref.watch(settingsProvider.select((s) => s.repairedDays));
    final rests = RhythmPlan.dates(ref.watch(settingsProvider.select((s) => s.restDays)));
    final waterTarget = ref.watch(settingsProvider.select((s) => s.waterTarget));
    final weightUnit = BodyLog.parse(ref.watch(settingsProvider.select((s) => s.weightUnit)));
    final calm = gentle || faith;
    final meals = ref.watch(mealsProvider).value ?? const <MealRow>[];
    final fasts = ref.watch(fastsProvider).value ?? const <FastRow>[];
    final water = ref.watch(waterProvider).value ?? const <WaterRow>[];
    final weights = ref.watch(weightsProvider).value ?? const <WeightRow>[];
    final days = want30 && premium ? 30 : 7;
    final clock = widget.now ?? DateTime.now();
    final series = _series(meals, clock, days);
    final fastSeries = _fastHours(fasts, clock, days);
    final waterSeries = _water(water, clock, days);
    final weightSeries = DayKey.latest([
      for (final row in weights) (ms: row.timestamp, value: BodyLog.chartValue(row.kg, weightUnit)),
    ], clock, days);
    final notes = ref.watch(checkInsProvider).value ?? const <CheckInRow>[];
    final insight = WeekInsight.line(
      notes: [for (final note in notes) (atMs: note.timestamp, level: note.level)],
      mealTimes: [for (final meal in meals) meal.timestamp],
      gentle: gentle,
      faith: faith,
      clock: clock,
    );
    final feelLine = FeelInsight.line(
      fasts: fasts,
      water: water,
      waterTarget: waterTarget,
      gentle: gentle,
      faith: faith,
      clock: clock,
    );
    final chosen = switch (metric) {
      1 => fastSeries,
      2 => waterSeries,
      3 => weightSeries,
      _ => series,
    };
    final title = switch (metric) {
      1 => 'Fasting',
      2 => 'Water',
      3 => 'Weight',
      _ => 'Calories',
    };
    final stamps = [for (final m in meals) MealStamp(timestampMs: m.timestamp, calories: m.calories, withinWindow: m.withinWindow)];
    final marks = [
      for (var i = days - 1; i >= 0; i--)
        FastingEngine.markDay(
          day: DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: i)),
          meals: stamps,
          settings: fasting,
          hideCalorieMiss: gentle,
          repairedDays: repaired,
          restDays: rests,
        ),
    ];
    return FScaffold(
      header: const FHeader(title: Text('Progress')),
      child: ListView(
        physics: SnapScroll.physics,
        scrollCacheExtent: const ScrollCacheExtent.pixels(900),
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapInsets.bottom),
        children: [
          const CheckInBanner(),
          Text(feelLine, key: const Key('feel-insight'), style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
          const SizedBox(height: 12),
          RhythmCard(
            marks: marks,
            days: [for (var i = days - 1; i >= 0; i--) DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: i))],
            gentle: gentle,
            faith: faith,
            feels: RhythmShare.feelsFor(fasts, [for (var i = days - 1; i >= 0; i--) DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: i))]),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              PillButton(label: calm ? 'Week' : '7D', selected: days == 7, onPress: () => setState(() => want30 = false)),
              const SizedBox(width: 8),
              PillButton(label: calm ? 'Month' : '30D', selected: days == 30, enabled: premium, onPress: () => setState(() => want30 = true)),
            ],
          ),
          const SizedBox(height: 10),
          SnapFade(
            child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                PillButton(label: 'Calories', selected: metric == 0, onPress: () => setState(() => metric = 0)),
                const SizedBox(width: 8),
                PillButton(label: 'Fasting', selected: metric == 1, onPress: () => setState(() => metric = 1)),
                const SizedBox(width: 8),
                PillButton(label: 'Water', selected: metric == 2, onPress: () => setState(() => metric = 2)),
                const SizedBox(width: 8),
                PillButton(label: 'Weight', selected: metric == 3, onPress: () => setState(() => metric = 3)),
              ],
            ),
            ),
          ),
          const SizedBox(height: 10),
          Text(progressInsight(gentle: gentle, faith: faith, metric: metric, series: chosen)),
          if (!gentle && !faith) ...[
            const SizedBox(height: 8),
            for (final line in WeekDigest.summarize(
              meals: meals,
              fasts: fasts,
              water: water,
              clock: clock,
              days: days,
              waterTarget: waterTarget,
            ))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(line, style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
              ),
          ],
          if (!gentle && !faith) ...[
            const SizedBox(height: 10),
            LayoutBuilder(
            builder: (context, constraints) {
              final tile = (constraints.maxWidth - 16) / 3;
              final width = tile >= 96 ? tile : constraints.maxWidth;
              final latest = chosen.isEmpty ? 0 : chosen.last;
              final first = chosen.isEmpty ? 0 : chosen.first;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (metric == 3) ...[
                    _kpi(width, 'Latest', '${latest.toStringAsFixed(1)} ${weightUnit.name}'),
                    _kpi(width, 'Change', '${(latest - first).toStringAsFixed(1)} ${weightUnit.name}'),
                  ] else ...[
                    _kpi(width, 'Total', '${chosen.fold<int>(0, (a, b) => a + b)}'),
                    _kpi(width, 'Average', '${chosen.isEmpty ? 0 : (chosen.fold<int>(0, (a, b) => a + b) / chosen.length).round()}'),
                    _kpi(width, 'Latest', '$latest'),
                  ],
                ],
              );
            },
          ),
          ],
          const SizedBox(height: 10),
          HairlineCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MicroLabel(title),
                const SizedBox(height: 4),
                Text(calm ? 'This stretch' : 'Last $days days', style: calm ? SnapType.caption.copyWith(color: SnapColors.of(context).label) : SnapType.figures(SnapType.caption.copyWith(color: SnapColors.of(context).label))),
                const SizedBox(height: 12),
                SizedBox(
                  height: 190,
                  child: _chart(
                    chosen,
                    calm,
                    [for (var i = days - 1; i >= 0; i--) DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: i))],
                    metric == 3,
                    metric == 3 ? weightUnit.name : '',
                  ),
                ),
                if (metric == 3) ...[
                  const SizedBox(height: 8),
                  Text(
                    TrendLine.tone(TrendLine.ema(chosen), gentle: gentle),
                    key: const Key('weight-trend'),
                    style: SnapType.caption.copyWith(color: SnapColors.of(context).label),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    chosen.every((value) => value <= 0) ? ChartCopy.empty : (gentle ? ChartCopy.legendGentle : ChartCopy.legend),
                    key: const Key('weight-legend'),
                    style: SnapType.caption.copyWith(color: SnapColors.of(context).label),
                  ),
                ],
                const SizedBox(height: 8),
                SnapButton(
                  variant: .outline,
                  onPress: () => showSnapSheet<void>(
                    context: context,
                    title: 'Weight',
                    child: const WeightLogSheet(),
                  ),
                  label: '+ Log weight',
                ),
                if (metric == 3 && weights.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SnapButton(
                    key: const Key('weight-same'),
                    variant: .outline,
                    label: gentle ? ChartCopy.sameGentle : ChartCopy.same,
                    onPress: () {
                      final latest = weights.first;
                      unawaited(ref.read(dbProvider).insertWeight(DateTime.now().millisecondsSinceEpoch, latest.kg));
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          HairlineCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MicroLabel('Consistency'),
                const SizedBox(height: 8),
                Text('A quiet day pauses. It does not wipe the week.', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
                const SizedBox(height: 12),
                HeatStrip(
                  marks: marks,
                  hideCounts: calm,
                  days: [for (var i = days - 1; i >= 0; i--) DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: i))],
                  mended: repaired,
                  onDay: (index) {
                    final day = DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: days - 1 - index));
                    final mark = marks[index];
                    final ymd = day.year * 10000 + day.month * 100 + day.day;
                    final line = repaired.contains(ymd)
                        ? 'This day was mended. One quiet repair a week.'
                        : mark == DayMark.good
                            ? 'A day with rhythm.'
                            : 'A rest day. The slate mark is a pause.';
                    showSnapSheet<void>(context: context, title: calm ? 'This day' : '${day.month}/${day.day}', child: Text(line, style: SnapType.body));
                  },
                ),
              ],
            ),
          ),
          if (!premium) ...[
            const SizedBox(height: 12),
            HairlineCard(
              child: Text(calm
                  ? 'Longer charts are part of Premium. SnapFast has no ads. The switch on Me is a staging preview and does not charge anything.'
                  : '30-day charts are part of Premium. SnapFast has no ads. The switch on Me is a staging preview and does not charge anything.'),
            ),
          const SizedBox(height: 12),
          Text(insight, key: const Key('week-insight'), style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
          ],
        ],
      ),
    );
  }

  List<int> _series(List<MealRow> meals, DateTime clock, int days) {
    return DayKey.sum([for (final meal in meals) (ms: meal.timestamp, value: meal.calories)], clock, days);
  }

  List<int> _fastHours(List<FastRow> fasts, DateTime clock, int days) {
    return DayKey.sum([
      for (final fast in fasts)
        if (fast.endMs != null) (ms: fast.startMs, value: ((fast.endMs! - fast.startMs) / 3600000).round()),
    ], clock, days);
  }

  List<int> _water(List<WaterRow> water, DateTime clock, int days) {
    return DayKey.sum([for (final drop in water) (ms: drop.timestamp, value: drop.ml)], clock, days);
  }

  Widget _kpi(double width, String label, String value) {
    return SizedBox(
      width: width,
      child: HairlineCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
            const SizedBox(height: 4),
            Text(value, style: SnapType.figures(SnapType.value)),
          ],
        ),
      ),
    );
  }

  Widget _chart(List<int> series, bool hideNumbers, List<DateTime> days, bool weight, String suffix) {
    final colors = SnapColors.of(context);
    final meal = SnapPalette.of(context).meal;
    String stamp(int i) {
      if (i < 0 || i >= days.length) return '';
      final day = days[i];
      return '${day.month}/${day.day}';
    }
    if (!weight) {
      final peak = series.fold<int>(0, (a, b) => a > b ? a : b);
      final last = series.length - 1;
      final mid = last ~/ 2;
      return Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < series.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: hideNumbers ? (series[i] > 0 ? 'Logged day' : 'Quiet day') : '${stamp(i)} ${series[i]}${suffix.isEmpty ? '' : ' $suffix'}',
                      child: GestureDetector(
                      onTap: () => setState(() => _tip = hideNumbers ? (series[i] > 0 ? 'Logged' : 'Quiet') : '${stamp(i)} ${series[i]}${suffix.isEmpty ? '' : ' $suffix'}'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: TweenAnimationBuilder<double>(
                          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 420),
                          curve: Curves.easeOutCubic,
                          tween: Tween(
                            begin: MediaQuery.disableAnimationsOf(context) ? _barFactor(series[i], peak, hideNumbers) : 0.05,
                            end: _barFactor(series[i], peak, hideNumbers),
                          ),
                          builder: (context, value, _) => FractionallySizedBox(
                            alignment: Alignment.bottomCenter,
                            heightFactor: value,
                            child: DecoratedBox(decoration: BoxDecoration(color: meal, borderRadius: BorderRadius.circular(3))),
                          ),
                        ),
                      ),
                    ),
                    ),
                  ),
              ],
            ),
          ),
          if (!hideNumbers)
            Row(
              children: [
                Expanded(child: Text(stamp(0), style: SnapType.figures(SnapType.caption.copyWith(color: colors.label)))),
                Expanded(child: Text(stamp(mid), textAlign: TextAlign.center, style: SnapType.figures(SnapType.caption.copyWith(color: colors.label)))),
                Expanded(child: Text(stamp(last), textAlign: TextAlign.right, style: SnapType.figures(SnapType.caption.copyWith(color: colors.label)))),
              ],
            ),
          if (_tip != null) Text(_tip!, style: SnapType.figures(SnapType.caption.copyWith(color: colors.text))),
        ],
      );
    }
    final maxValue = series.fold<int>(0, (a, b) => a > b ? a : b);
    final minValue = series.where((v) => v > 0).fold<int>(maxValue, (a, b) => a < b ? a : b);
    final maxY = maxValue <= 0 ? 1.0 : maxValue * 1.08;
    final minY = maxValue <= 0 ? 0.0 : (minValue * 0.92);
    final spots = [
      for (var i = 0; i < series.length; i++) FlSpot(i.toDouble(), hideNumbers ? (series[i] > 0 ? 1 : 0) : series[i].toDouble()),
    ];
    final smoothed = TrendLine.ema(series);
    final trendSpots = [
      for (var i = 0; i < smoothed.length; i++)
        if (smoothed[i] != null) FlSpot(i.toDouble(), hideNumbers ? 1.35 : smoothed[i]!),
    ];
    return RepaintBoundary(
      child: LineChart(
      LineChartData(
        minY: hideNumbers ? 0 : minY,
        maxY: hideNumbers ? (series.any((v) => v > 0) ? 2 : 1) : maxY,
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: colors.hairline, strokeWidth: 1)),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => colors.sheet,
            getTooltipItems: (touched) => [
              for (final spot in touched)
                LineTooltipItem(
                  hideNumbers ? (spot.y > 0 ? 'Logged' : 'Quiet') : '${stamp(spot.x.round())} ${spot.y.toStringAsFixed(1)}${suffix.isEmpty ? '' : ' $suffix'}',
                  SnapType.figures(SnapType.caption.copyWith(color: colors.text)),
                ),
            ],
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              getTitlesWidget: (value, meta) => Text(hideNumbers ? '' : value.toStringAsFixed(1), style: SnapType.figures(SnapType.caption.copyWith(color: colors.label))),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final i = value.round();
                final last = series.length - 1;
                final mid = last ~/ 2;
                if (hideNumbers || (i != 0 && i != mid && i != last)) return const SizedBox.shrink();
                return Text(stamp(i), style: SnapType.figures(SnapType.caption.copyWith(color: colors.label)));
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: meal,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [meal.withValues(alpha: 0.28), meal.withValues(alpha: 0)],
              ),
            ),
          ),
          if (trendSpots.length >= 2)
            LineChartBarData(
              spots: trendSpots,
              isCurved: true,
              color: SnapPalette.of(context).fasting,
              barWidth: 2.5,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [SnapPalette.of(context).fasting.withValues(alpha: 0.22), SnapPalette.of(context).fasting.withValues(alpha: 0)],
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

double _barFactor(int value, int peak, bool hideNumbers) {
  if (peak == 0) return 0.05;
  if (hideNumbers) return value > 0 ? 0.7 : 0.08;
  return (value / peak).clamp(0.05, 1);
}

/// Trend line for Progress. Gentle and faith stay descriptive, without scores.
String progressInsight({
  required bool gentle,
  required bool faith,
  required int metric,
  required List<int> series,
}) {
  if (gentle) return 'A quiet look at this stretch. Numbers stay tucked away.';
  if (faith) return 'A quiet stretch. Rest days stay part of the rhythm.';
  if (series.length < 2) return 'A few more days will show the shape of this window.';
  final delta = series.last - series.first;
  final subject = switch (metric) {
    1 => 'Fasting time',
    2 => 'Hydration',
    3 => 'Weight',
    _ => 'Intake',
  };
  if (delta == 0) return '$subject is steady across this window.';
  if (delta > 0) return '$subject is higher than the start of this window.';
  return '$subject is lower than the start of this window.';
}
