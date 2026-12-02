import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/db.dart';
import '../domain/fasting.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key, this.now});

  final DateTime? now;

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  var want30 = false;
  final weightInput = TextEditingController();

  @override
  void dispose() {
    weightInput.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final meals = ref.watch(mealsProvider).value ?? const <MealRow>[];
    final fasts = ref.watch(fastsProvider).value ?? const <FastRow>[];
    final water = ref.watch(waterProvider).value ?? const <WaterRow>[];
    final weights = ref.watch(weightsProvider).value ?? const <WeightRow>[];
    final days = want30 && settings.premium ? 30 : 7;
    final clock = widget.now ?? DateTime.now();
    final series = _series(meals, clock, days);
    final fastSeries = _fastHours(fasts, clock, days);
    final waterSeries = _water(water, clock, days);
    final stamps = [for (final m in meals) MealStamp(timestampMs: m.timestamp, calories: m.calories, withinWindow: m.withinWindow)];
    final marks = [
      for (var i = days - 1; i >= 0; i--)
        FastingEngine.markDay(
          day: DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: i)),
          meals: stamps,
          settings: settings.fasting,
          hideCalorieMiss: settings.hideNumbers,
          repairedDays: settings.repairedDays,
        ),
    ];
    return FScaffold(
      header: const FHeader(title: Text('Progress')),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Row(
            children: [
              PillButton(label: '7 days', selected: days == 7, onPress: () => setState(() => want30 = false)),
              const SizedBox(width: 8),
              PillButton(label: '30 days', selected: days == 30, enabled: settings.premium, onPress: () => setState(() => want30 = true)),
            ],
          ),
          const SizedBox(height: 12),
          HairlineCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MicroLabel(settings.hideNumbers ? 'Meals' : 'Calories'),
                const SizedBox(height: 4),
                Text('Last $days days', style: const TextStyle(color: SnapTokens.label, fontSize: 12)),
                const SizedBox(height: 12),
                SizedBox(height: 190, child: _chart(series, settings.hideNumbers)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _metricCard(settings.hideNumbers ? 'Fasts' : 'Fasting hours', fastSeries, settings.hideNumbers),
          const SizedBox(height: 12),
          _metricCard(settings.hideNumbers ? 'Water' : 'Water, ml', waterSeries, settings.hideNumbers),
          if (!settings.hideNumbers) ...[
            const SizedBox(height: 12),
            _weightCard(weights),
          ],
          const SizedBox(height: 12),
          HairlineCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MicroLabel('Consistency'),
                const SizedBox(height: 8),
                const Text('A quiet day pauses. It does not wipe the week.', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
                const SizedBox(height: 12),
                HeatStrip(marks: marks),
              ],
            ),
          ),
          if (!settings.premium) ...[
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
    final start = DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: days - 1));
    return [
      for (var i = 0; i < days; i++)
        meals.where((m) {
          final t = DateTime.fromMillisecondsSinceEpoch(m.timestamp);
          final day = start.add(Duration(days: i));
          return t.year == day.year && t.month == day.month && t.day == day.day;
        }).fold<int>(0, (a, m) => a + m.calories),
    ];
  }

  List<int> _fastHours(List<FastRow> fasts, DateTime clock, int days) {
    return _foldDays(clock, days, (day) {
      return fasts.where((fast) => _same(fast.startMs, day) && fast.endMs != null).fold<int>(0, (sum, fast) => sum + ((fast.endMs! - fast.startMs) / 3600000).round());
    });
  }

  List<int> _water(List<WaterRow> water, DateTime clock, int days) {
    return _foldDays(clock, days, (day) => water.where((drop) => _same(drop.timestamp, day)).fold<int>(0, (sum, drop) => sum + drop.ml));
  }

  List<int> _foldDays(DateTime clock, int days, int Function(DateTime day) value) {
    final start = DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: days - 1));
    return [for (var i = 0; i < days; i++) value(start.add(Duration(days: i)))];
  }

  bool _same(int ms, DateTime day) {
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    return t.year == day.year && t.month == day.month && t.day == day.day;
  }

  Widget _metricCard(String label, List<int> series, bool hideNumbers) {
    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MicroLabel(label),
          const SizedBox(height: 12),
          SizedBox(height: 160, child: _chart(series, hideNumbers)),
        ],
      ),
    );
  }

  Widget _weightCard(List<WeightRow> weights) {
    final series = _foldDays(widget.now ?? DateTime.now(), want30 && ref.read(settingsProvider).premium ? 30 : 7, (day) {
      final logged = weights.where((row) => _same(row.timestamp, day)).toList();
      if (logged.isEmpty) return 0;
      return logged.first.kg.round();
    });
    return HairlineCard(
      child: Column(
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
          const SizedBox(height: 12),
          SizedBox(height: 160, child: _chart(series, false)),
        ],
      ),
    );
  }

  Widget _chart(List<int> series, bool hideNumbers) {
    final maxY = (series.fold<int>(0, (a, b) => a > b ? a : b) + 100).toDouble();
    final spots = [
      for (var i = 0; i < series.length; i++) FlSpot(i.toDouble(), hideNumbers ? (series[i] > 0 ? 1 : 0) : series[i].toDouble()),
    ];
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: hideNumbers ? (series.any((v) => v > 0) ? 2 : 1) : maxY,
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => const FlLine(color: SnapTokens.hairline, strokeWidth: 1)),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => SnapTokens.sheet,
            getTooltipItems: (touched) => [
              for (final spot in touched)
                LineTooltipItem(
                  hideNumbers ? (spot.y > 0 ? 'Logged' : 'Quiet') : spot.y.toInt().toString(),
                  const TextStyle(color: SnapTokens.text, fontSize: 12, fontFeatures: [FontFeature.tabularFigures()]),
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
              getTitlesWidget: (value, meta) => Text(hideNumbers ? '' : value.toInt().toString(), style: const TextStyle(color: SnapTokens.label, fontSize: 10, fontFeatures: [FontFeature.tabularFigures()])),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: series.length > 7 ? 7 : 1,
              getTitlesWidget: (value, meta) {
                final i = value.round();
                if (i < 0 || i >= series.length) return const SizedBox.shrink();
                return Text('${i + 1}', style: const TextStyle(color: SnapTokens.label, fontSize: 10, fontFeatures: [FontFeature.tabularFigures()]));
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: SnapTokens.meal,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [SnapTokens.meal.withValues(alpha: 0.28), SnapTokens.meal.withValues(alpha: 0)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
