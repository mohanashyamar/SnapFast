import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../data/db.dart';
import '../domain/fasting.dart';
import '../domain/prayer.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/fast_ring.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final meals = ref.watch(mealsProvider).value ?? const <MealRow>[];
    final water = ref.watch(waterProvider).value ?? const <WaterRow>[];
    final clock = now ?? DateTime.now();
    final status = FastingEngine.status(settings.fasting, clock);
    final elapsed = FastingEngine.elapsedHours(status, clock);
    final stage = FastingEngine.stageAt(elapsed);
    final stamps = meals.map((m) => MealStamp(timestampMs: m.timestamp, calories: m.calories, withinWindow: m.withinWindow)).toList();
    final count = FastingEngine.streak(meals: stamps, settings: settings.fasting, hideCalorieMiss: settings.hideNumbers, today: clock);
    final center = settings.hideNumbers
        ? (status.fastingOff || status.inEatingWindow ? 'Eating' : 'Fasting')
        : (status.nextChange == null ? '—' : FastingEngine.clock(status.nextChange!.difference(clock)));
    final eaten = meals.where((m) {
      final t = DateTime.fromMillisecondsSinceEpoch(m.timestamp);
      return t.year == clock.year && t.month == clock.month && t.day == clock.day;
    }).fold<int>(0, (a, m) => a + m.calories);
    final drunk = water.where((w) {
      final t = DateTime.fromMillisecondsSinceEpoch(w.timestamp);
      return t.year == clock.year && t.month == clock.month && t.day == clock.day;
    }).fold<int>(0, (a, w) => a + w.ml);
    final ramadan = Hijri.isRamadan(clock, settings.ramadanMode);
    final city = City.byId(settings.cityId);

    return FScaffold(
      header: const FHeader(title: Text('Today')),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Center(
            child: GestureDetector(
              onTap: () => context.push('/timer'),
              child: FastRing(
                progress: status.fastingOff ? 0 : (status.inEatingWindow ? 0 : status.progress),
                elapsedHours: elapsed,
                goalHours: status.targetHours,
                color: status.inEatingWindow ? SnapTokens.meal : SnapTokens.fasting,
                center: center,
                subtitle: status.fastingOff ? 'Fasting paused' : stage.label,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!settings.faith) _week(clock, stamps, settings),
          if (!settings.hideScores)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('$count day streak', key: const Key('streak-count'), style: const TextStyle(color: SnapTokens.label, fontSize: 12)),
            ),
          const SizedBox(height: 16),
          FCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(settings.hideNumbers ? 'Meals logged' : '$eaten / ${status.calorieTarget} kcal', style: const TextStyle(fontSize: 15, color: SnapTokens.meal, fontFeatures: [FontFeature.tabularFigures()])),
                  const SizedBox(height: 8),
                  Text(settings.hideNumbers ? 'Water' : '$drunk / ${settings.waterTarget} ml', style: const TextStyle(color: SnapTokens.label, fontSize: 12)),
                  const SizedBox(height: 8),
                  FButton(
                    variant: .outline,
                    onPress: () => ref.read(dbProvider).insertWater(clock.millisecondsSinceEpoch, 250),
                    child: const Text('Add 250 ml'),
                  ),
                ],
              ),
            ),
          ),
          if (ramadan) ...[
            const SizedBox(height: 12),
            FCard(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(PrayerCalc.day(clock, city).label, style: const TextStyle(fontSize: 15, fontFeatures: [FontFeature.tabularFigures()])),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _week(DateTime clock, List<MealStamp> stamps, settings) {
    final start = DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: clock.weekday - 1));
    return Row(
      key: const Key('week-dots'),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++)
          _dot(FastingEngine.markDay(day: start.add(Duration(days: i)), meals: stamps, settings: settings.fasting, hideCalorieMiss: settings.hideNumbers)),
      ],
    );
  }

  Widget _dot(DayMark mark) {
    final color = switch (mark) {
      DayMark.good => SnapTokens.fasting,
      DayMark.pause => SnapTokens.pause,
      DayMark.miss => SnapTokens.pause,
    };
    return Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
  }
}
