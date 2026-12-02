import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/db.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final meals = ref.watch(mealsProvider).value ?? const <MealRow>[];
    final days = settings.premium ? 30 : 7;
    final clock = now ?? DateTime.now();
    final series = _series(meals, clock, days);
    return FScaffold(
      header: const FHeader(title: Text('Progress')),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          FCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(settings.hideNumbers ? 'Meals, last $days days' : 'Calories, last $days days', style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 12),
                  SizedBox(height: 180, child: _chart(series, settings.hideNumbers)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!settings.premium)
            const FCard(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('30-day charts are part of Premium. SnapFast has no ads. The switch on Me is a staging preview and does not charge anything.'),
              ),
            ),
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
        }).fold<int>(0, (a, m) => a + (m.calories)),
    ];
  }

  Widget _chart(List<int> series, bool hideNumbers) {
    final maxY = (series.fold<int>(0, (a, b) => a > b ? a : b) + 100).toDouble();
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: hideNumbers ? (series.any((v) => v > 0) ? 2 : 1) : maxY,
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (value, meta) => Text(hideNumbers ? '' : value.toInt().toString(), style: const TextStyle(color: SnapTokens.label, fontSize: 10)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: series.length > 7 ? 7 : 1,
              getTitlesWidget: (value, meta) {
                final i = value.round();
                if (i < 0 || i >= series.length) return const SizedBox.shrink();
                return Text('${i + 1}', style: const TextStyle(color: SnapTokens.label, fontSize: 10));
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < series.length; i++) FlSpot(i.toDouble(), hideNumbers ? (series[i] > 0 ? 1 : 0) : series[i].toDouble()),
            ],
            color: SnapTokens.meal,
            barWidth: 2,
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }
}
