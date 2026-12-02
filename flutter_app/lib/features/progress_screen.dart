import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/db.dart';
import '../domain/day.dart';
import '../domain/fasting.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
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
  final weightInput = TextEditingController();

  @override
  void dispose() {
    weightInput.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final premium = ref.watch(settingsProvider.select((s) => s.premium));
    final gentle = ref.watch(settingsProvider.select((s) => s.gentle));
    final fasting = ref.watch(settingsProvider.select((s) => s.fasting));
    final repaired = ref.watch(settingsProvider.select((s) => s.repairedDays));
    final meals = ref.watch(mealsProvider).value ?? const <MealRow>[];
    final fasts = ref.watch(fastsProvider).value ?? const <FastRow>[];
    final water = ref.watch(waterProvider).value ?? const <WaterRow>[];
    final weights = ref.watch(weightsProvider).value ?? const <WeightRow>[];
    final days = want30 && premium ? 30 : 7;
    final clock = widget.now ?? DateTime.now();
    final series = _series(meals, clock, days);
    final fastSeries = _fastHours(fasts, clock, days);
    final waterSeries = _water(water, clock, days);
    final weightSeries = DayKey.latest([for (final row in weights) (ms: row.timestamp, value: row.kg.round())], clock, days);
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
        ),
    ];
    return FScaffold(
      header: const FHeader(title: Text('Progress')),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          RhythmCard(marks: marks, days: [for (var i = days - 1; i >= 0; i--) DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: i))], gentle: gentle, faith: ref.watch(settingsProvider.select((s) => s.faith))),
          const SizedBox(height: 12),
          Row(
            children: [
              PillButton(label: '7D', selected: days == 7, onPress: () => setState(() => want30 = false)),
              const SizedBox(width: 8),
              PillButton(label: '30D', selected: days == 30, enabled: premium, onPress: () => setState(() => want30 = true)),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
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
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final tile = (constraints.maxWidth - 16) / 3;
              final width = tile >= 96 ? tile : constraints.maxWidth;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _kpi(width, 'Total', gentle ? (chosen.any((v) => v > 0) ? 'Logged' : 'Quiet') : '${chosen.fold<int>(0, (a, b) => a + b)}'),
                  _kpi(width, 'Average', gentle ? '—' : '${chosen.isEmpty ? 0 : (chosen.fold<int>(0, (a, b) => a + b) / chosen.length).round()}'),
                  _kpi(width, 'Latest', gentle ? (chosen.isNotEmpty && chosen.last > 0 ? 'Logged' : 'Quiet') : '${chosen.isEmpty ? 0 : chosen.last}'),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          HairlineCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MicroLabel(title),
                const SizedBox(height: 4),
                Text('Last $days days', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
                const SizedBox(height: 12),
                SizedBox(height: 190, child: _chart(chosen, gentle)),
                const SizedBox(height: 8),
                FButton(
                  variant: .outline,
                  onPress: () => showFSheet<void>(
                    context: context,
                    side: .btt,
                    mainAxisMaxRatio: 0.72,
                    builder: (sheet) => Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      child: _weightSheet(weights),
                    ),
                  ),
                  child: const Text('+ Log weight'),
                ),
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
                Text('A quiet day pauses. It does not wipe the week.', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
                const SizedBox(height: 12),
                HeatStrip(marks: marks, hideCounts: gentle),
              ],
            ),
          ),
          if (!premium) ...[
            const SizedBox(height: 12),
            const HairlineCard(
              child: Text('30-day charts are part of Premium. SnapFast has no ads. The switch on Me is a staging preview and does not charge anything.'),
            ),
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
            Text(label, style: TextStyle(color: SnapColors.of(context).label, fontSize: 11)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 14, fontFeatures: [FontFeature.tabularFigures()])),
          ],
        ),
      ),
    );
  }

  Widget _weightSheet(List<WeightRow> weights) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MicroLabel('Weight'),
        const SizedBox(height: 8),
        FTextField(control: .managed(controller: weightInput), label: const Text('Kilograms'), keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        FButton(
          onPress: () async {
            final kg = double.tryParse(weightInput.text.replaceAll(',', '.'));
            if (kg == null || kg < 30 || kg > 300) return;
            await ref.read(dbProvider).insertWeight(DateTime.now().millisecondsSinceEpoch, kg);
            if (!mounted) return;
            weightInput.clear();
          },
          child: const Text('Log weight'),
        ),
        const SizedBox(height: 8),
        for (final row in weights.take(5))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Expanded(child: Text('${row.kg} kg', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]))),
                FButton(variant: .ghost, onPress: () => ref.read(dbProvider).deleteWeight(row.id), child: const Text('Delete')),
              ],
            ),
          ),
      ],
    );
  }

  Widget _chart(List<int> series, bool hideNumbers) {
    final colors = SnapColors.of(context);
    final meal = SnapPalette.of(context).meal;
    final maxY = (series.fold<int>(0, (a, b) => a > b ? a : b) + 100).toDouble();
    final spots = [
      for (var i = 0; i < series.length; i++) FlSpot(i.toDouble(), hideNumbers ? (series[i] > 0 ? 1 : 0) : series[i].toDouble()),
    ];
    return RepaintBoundary(
      child: LineChart(
      LineChartData(
        minY: 0,
        maxY: hideNumbers ? (series.any((v) => v > 0) ? 2 : 1) : maxY,
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: colors.hairline, strokeWidth: 1)),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => colors.sheet,
            getTooltipItems: (touched) => [
              for (final spot in touched)
                LineTooltipItem(
                  hideNumbers ? (spot.y > 0 ? 'Logged' : 'Quiet') : spot.y.toInt().toString(),
                  TextStyle(color: colors.text, fontSize: 12, fontFeatures: const [FontFeature.tabularFigures()]),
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
              reservedSize: 36,
              getTitlesWidget: (value, meta) => Text(hideNumbers ? '' : value.toInt().toString(), style: TextStyle(color: colors.label, fontSize: 10, fontFeatures: const [FontFeature.tabularFigures()])),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: series.length > 7 ? 7 : 1,
              getTitlesWidget: (value, meta) {
                final i = value.round();
                if (i < 0 || i >= series.length) return const SizedBox.shrink();
                return Text('${i + 1}', style: TextStyle(color: colors.label, fontSize: 10, fontFeatures: const [FontFeature.tabularFigures()]));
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
        ],
      ),
      ),
    );
  }
}
