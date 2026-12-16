import 'dart:async';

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
import '../domain/pebbles.dart';
import '../domain/steady_days.dart';
import '../domain/rhythm_share.dart';
import '../widgets/snap_curve.dart';
import '../domain/week_insight.dart';
import '../domain/week_stats.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/check_in_banner.dart';
import '../widgets/chrome.dart';
import '../widgets/month_calendar.dart';
import '../widgets/pebble_badge.dart';
import '../widgets/steady_days_strip.dart';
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
  var _asked = false;

  void _offerReveal({required bool calm, required bool haptics}) {
    if (_asked || pebbleRevealInTests() || PebbleSession.presented || PebbleSession.pending.isEmpty) return;
    _asked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = PebbleSession.take();
      final pebble = id == null ? null : PebbleBook.byId(id);
      if (pebble == null) return;
      unawaited(PebbleUnlock.show(context, pebble, calm: calm, enabled: haptics));
    });
  }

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
    final mealsAsync = ref.watch(mealsProvider);
    final meals = mealsAsync.value ?? const <MealRow>[];
    final looking = mealsAsync.isLoading && !mealsAsync.hasValue;
    final earned = {for (final row in ref.watch(milestoneProvider).value ?? const <Milestone>[]) row.id};
    final haptics = ref.watch(settingsProvider.select((s) => s.haptics));
    _offerReveal(calm: calm, haptics: haptics);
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
    final weekDays = FastingEngine.calendarWeek(clock);
    final today = DateTime(clock.year, clock.month, clock.day);
    final elapsed = weekDays.where((day) => !day.isAfter(today)).length;
    final ahead = [for (final day in weekDays) day.isAfter(today)];
    final weekChosen = switch (metric) {
      1 => DayKey.sumOn([
          for (final fast in fasts)
            if (fast.endMs != null) (ms: fast.startMs, value: ((fast.endMs! - fast.startMs) / 3600000).round()),
        ], weekDays),
      2 => DayKey.sumOn([for (final drop in water) (ms: drop.timestamp, value: drop.ml)], weekDays),
      3 => DayKey.latestOn([
          for (final row in weights) (ms: row.timestamp, value: BodyLog.chartValue(row.kg, weightUnit)),
        ], weekDays),
      _ => DayKey.sumOn([for (final meal in meals) (ms: meal.timestamp, value: meal.calories)], weekDays),
    };
    final chartSeries = days == 7 ? weekChosen : chosen;
    final stamps = [for (final m in meals) MealStamp(timestampMs: m.timestamp, calories: m.calories, withinWindow: m.withinWindow)];
    final markDays = [for (var i = days - 1; i >= 0; i--) DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: i))];
    final rawMarks = [
      for (final day in markDays)
        FastingEngine.markDay(
          day: day,
          meals: stamps,
          settings: fasting,
          hideCalorieMiss: gentle,
          repairedDays: repaired,
          restDays: rests,
          now: clock,
        ),
    ];
    final marks = SteadyDays.cover(days: markDays, marks: rawMarks);
    final rawWeek = [
      for (final day in weekDays)
        FastingEngine.markDay(
          day: day,
          meals: stamps,
          settings: fasting,
          hideCalorieMiss: gentle,
          repairedDays: repaired,
          restDays: rests,
          now: clock,
        ),
    ];
    final weekMarks = SteadyDays.cover(days: weekDays, marks: rawWeek);
    final steadyTotal = SteadyDays.total(
      meals: stamps,
      settings: fasting,
      hideCalorieMiss: gentle,
      today: clock,
      repairedDays: repaired,
      restDays: rests,
    );
    final curve = SizedBox(
      key: const Key('progress-curve'),
      height: 132,
      child: _chart(
        chartSeries,
        calm,
        days == 7 ? weekDays : [for (var i = days - 1; i >= 0; i--) today.subtract(Duration(days: i))],
        metric == 3,
        metric == 3 ? weightUnit.name : '',
        days == 7 ? ahead : const [],
      ),
    );
    return FScaffold(
      header: const FHeader(title: Text('Progress')),
      child: ListView(
        physics: SnapScroll.physics,
        scrollCacheExtent: const ScrollCacheExtent.pixels(900),
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapInsets.bottom),
        children: [
          if (looking)
            Padding(
              key: const Key('progress-loading'),
              padding: const EdgeInsets.only(bottom: SnapSpace.s3),
              child: Text('Looking back.', style: SnapType.body.copyWith(color: SnapColors.of(context).label)),
            ),
          const CheckInBanner(),
          HairlineCard(
            key: const Key('insights-lead'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MicroLabel('Insights'),
                const SizedBox(height: 6),
                Text(progressInsight(gentle: gentle, faith: faith, metric: metric, series: chartSeries, through: days == 7 ? elapsed : null), style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
                const SizedBox(height: 4),
                Text(feelLine, key: const Key('feel-insight'), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
                const SizedBox(height: 8),
                Text(calm ? 'This stretch' : (days == 7 ? 'This week · $title' : 'Last $days days · $title'), style: calm ? SnapType.caption.copyWith(color: SnapColors.of(context).label) : SnapType.figures(SnapType.caption.copyWith(color: SnapColors.of(context).label))),
                const SizedBox(height: 8),
                curve,
              ],
            ),
          ),
          if (!calm) ...[
            const SizedBox(height: SnapSpace.s8),
            MonthCalendar(
              key: const Key('month-calendar'),
              now: clock,
              meals: stamps,
              settings: fasting,
              hideCalorieMiss: gentle,
              restDays: rests,
              repairedDays: repaired,
            ),
          ],
          const SizedBox(height: SnapSpace.s8),
          HairlineCard(
            key: const Key('steady-days'),
            child: SteadyDaysStrip(
              total: steadyTotal,
              week: weekMarks,
              numbers: !calm,
              restCovered: SteadyDays.coveredAny(rawWeek, weekMarks),
            ),
          ),
          const SizedBox(height: 12),
          RhythmCard(
            marks: weekMarks,
            days: weekDays,
            gentle: gentle,
            faith: faith,
            feels: RhythmShare.feelsFor(fasts, weekDays),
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PillButton(label: 'Calories', selected: metric == 0, onPress: () => setState(() => metric = 0)),
              PillButton(label: 'Fasting', selected: metric == 1, onPress: () => setState(() => metric = 1)),
              PillButton(label: 'Water', selected: metric == 2, onPress: () => setState(() => metric = 2)),
              PillButton(label: 'Weight', selected: metric == 3, onPress: () => setState(() => metric = 3)),
            ],
          ),
          const SizedBox(height: 10),
          if (metric == 3) ...[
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
            if (weights.isNotEmpty) ...[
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
            const SizedBox(height: 12),
          ],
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
                            ? 'A fasted day.'
                            : mark == DayMark.miss
                                ? 'A missed day. The slate mark is a pause, not a failure.'
                                : mark == DayMark.pause
                                    ? 'A rest day. The slate mark is a pause.'
                                    : mark == DayMark.upcoming
                                        ? 'This day has not arrived.'
                                        : 'No log this day.';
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
          const SizedBox(height: SnapSpace.s4),
          HairlineCard(
            key: const Key('pebble-shelf'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MicroLabel('Pebbles'),
                const SizedBox(height: SnapSpace.s2),
                Text(
                  calm ? 'Quiet stones. They stay.' : 'They stay. A quiet day does not take one back.',
                  style: SnapType.caption.copyWith(color: SnapColors.of(context).label),
                ),
                const SizedBox(height: SnapSpace.s3),
                BadgeShelf(earned: earned, calm: calm, haptics: haptics),
              ],
            ),
          ),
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

  Widget _chart(List<int> series, bool hideNumbers, List<DateTime> days, bool weight, String suffix, List<bool> ahead) {
    if (days.isEmpty) return const SizedBox.shrink();
    final values = [for (var i = 0; i < series.length; i++) hideNumbers ? (series[i] > 0 ? 1.0 : 0.0) : series[i].toDouble()];
    final smoothed = TrendLine.ema(series);
    final trend = weight ? [for (final point in smoothed) point == null ? null : (hideNumbers ? 1.35 : point)] : const <double?>[];
    final meal = weight ? SnapPalette.of(context).fasting : SnapPalette.of(context).meal;
    return SnapCurve(
      values: values,
      trend: trend,
      color: meal,
      trendColor: suffix.isEmpty ? SnapPalette.of(context).fasting : SnapPalette.of(context).meal,
      quiet: hideNumbers,
      ahead: ahead,
    );
  }
}

/// Trend line for Progress. Gentle and faith stay descriptive, without scores.
String progressInsight({
  required bool gentle,
  required bool faith,
  required int metric,
  required List<int> series,
  int? through,
}) {
  final end = through == null ? series.length : through.clamp(0, series.length);
  final window = series.take(end).toList();
  final logged = window.where((value) => value > 0).length;
  final span = window.length;
  final openWeek = series.length == 7 && end < series.length;
  final when = series.length == 7 ? (openWeek ? 'so far this week' : 'this week') : 'in this stretch';
  if (gentle || faith) {
    if (logged == 0) return 'Nothing is logged $when.';
    if (span > 0 && logged == span) return 'Every day $when has a log.';
    return 'Some days $when have a log.';
  }
  final loggedLine = switch (metric) {
    1 => 'You logged a fast on $logged of $span days $when.',
    2 => 'You logged water on $logged of $span days $when.',
    3 => 'You logged weight on $logged of $span days $when.',
    _ => 'You logged meals on $logged of $span days $when.',
  };
  return loggedLine;
}
