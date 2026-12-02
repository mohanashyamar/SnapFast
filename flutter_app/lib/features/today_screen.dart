import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../data/db.dart';
import '../data/settings.dart';
import '../domain/day.dart';
import '../domain/fasting.dart';
import '../domain/prayer.dart';
import '../state/providers.dart';
import '../domain/quiz.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/fast_ring.dart';
import '../widgets/live_clock.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LiveClock(now: now, child: const _TodayBody());
  }
}

class _TodayBody extends ConsumerWidget {
  const _TodayBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clock = LiveClock.read(context);
    final settings = ref.watch(settingsProvider);
    final meals = ref.watch(mealsProvider).value ?? const <MealRow>[];
    final water = ref.watch(waterProvider).value ?? const <WaterRow>[];
    final status = FastingEngine.status(settings.fasting, clock);
    final stamps = [for (final m in meals) MealStamp(timestampMs: m.timestamp, calories: m.calories, withinWindow: m.withinWindow)];
    final count = FastingEngine.streak(meals: stamps, settings: settings.fasting, hideCalorieMiss: settings.hideNumbers, today: clock);
    final todayMeals = meals.where((m) => DayKey.same(m.timestamp, clock)).toList();
    final eaten = todayMeals.fold<int>(0, (a, m) => a + m.calories);
    final protein = todayMeals.fold<double>(0, (a, m) => a + m.proteinG);
    final carbs = todayMeals.fold<double>(0, (a, m) => a + m.carbsG);
    final fat = todayMeals.fold<double>(0, (a, m) => a + m.fatG);
    final drunk = water.where((w) => DayKey.same(w.timestamp, clock)).fold<int>(0, (a, w) => a + w.ml);
    final ramadan = Hijri.isRamadan(clock, settings.ramadanMode);
    return FScaffold(
      header: const FHeader(title: Text('Today')),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          if (settings.gentle || settings.faith) ...[
            HairlineCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Text(_banner(settings), style: const TextStyle(fontSize: 13, height: 1.35, color: SnapTokens.label)),
            ),
            const SizedBox(height: 16),
          ],
          const Center(child: _TodayRing()),
          if (!settings.faith) ...[
            const SizedBox(height: 14),
            _week(clock, stamps, settings),
          ],
          if (!settings.hideScores)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text('$count day streak', key: const Key('streak-count'), style: const TextStyle(color: SnapTokens.label, fontSize: 12, fontFeatures: [FontFeature.tabularFigures()])),
            ),
          if (_canRepair(settings, clock, stamps)) ...[
            const SizedBox(height: 12),
            FButton(
              key: const Key('repair-yesterday'),
              variant: .outline,
              onPress: () {
                final pressed = LiveClock.read(context);
                final yesterday = DateTime(pressed.year, pressed.month, pressed.day).subtract(const Duration(days: 1));
                final day = WeeklyRepair.ymd(yesterday);
                final week = WeeklyRepair.weekStart(clock);
                ref.read(settingsProvider.notifier).patch((s) {
                  final used = s.repairWeek == week ? s.repairsUsed + 1 : 1;
                  return s.copyWith(repairWeek: week, repairsUsed: used, repairedDays: {...s.repairedDays, day});
                });
              },
              child: const Text('Repair yesterday'),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('One free repair a week. A missed day can be kept. It is not a score.', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
            ),
          ],
          const SizedBox(height: 18),
          const _TodayStage(),
          const SizedBox(height: 18),
          const MicroLabel('Protocol'),
          const SizedBox(height: 10),
          SingleChildScrollView(
            key: const Key('protocol-pills'),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final protocol in Protocol.all) ...[
                  PillButton(
                    label: protocol.label,
                    selected: settings.protocolId == protocol.id,
                    enabled: FastingEngine.protocolAllowed(protocol, gentleSupport: settings.gentleSupport),
                    onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(protocolId: protocol.id)),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          HairlineCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MicroLabel('Today'),
                const SizedBox(height: 12),
                Meter(
                  label: 'Calories',
                  color: SnapTokens.meal,
                  value: status.calorieTarget == 0 ? 0 : eaten / status.calorieTarget,
                  detail: settings.hideNumbers ? null : '$eaten / ${status.calorieTarget}',
                ),
                Meter(
                  label: 'Protein',
                  color: SnapTokens.meal,
                  value: settings.proteinTarget == 0 ? 0 : protein / settings.proteinTarget,
                  detail: settings.hideNumbers ? null : '${protein.round()} g',
                ),
                Meter(
                  label: 'Carbs',
                  color: SnapTokens.text,
                  value: settings.carbTarget == 0 ? 0 : carbs / settings.carbTarget,
                  detail: settings.hideNumbers ? null : '${carbs.round()} g',
                ),
                Meter(
                  label: 'Fat',
                  color: SnapTokens.fat,
                  value: settings.fatTarget == 0 ? 0 : fat / settings.fatTarget,
                  detail: settings.hideNumbers ? null : '${fat.round()} g',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          HairlineCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MicroLabel('Water'),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: SizedBox(
                    height: 8,
                    child: Stack(
                      children: [
                        const ColoredBox(color: SnapTokens.sheet, child: SizedBox.expand()),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: settings.waterTarget == 0 ? 0 : (drunk / settings.waterTarget).clamp(0, 1).toDouble()),
                          duration: const Duration(milliseconds: 450),
                          curve: Curves.easeOutCubic,
                          builder: (context, t, _) => FractionallySizedBox(widthFactor: t, child: const ColoredBox(color: SnapTokens.meal)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(settings.hideNumbers ? 'Logged today' : '$drunk / ${settings.waterTarget} ml', style: const TextStyle(color: SnapTokens.label, fontSize: 12, fontFeatures: [FontFeature.tabularFigures()])),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FButton(key: const Key('water-250'), variant: .outline, onPress: () => ref.read(dbProvider).insertWater(LiveClock.read(context).millisecondsSinceEpoch, 250), child: const Text('+250 ml')),
                    const SizedBox(width: 8),
                    FButton(key: const Key('water-500'), variant: .outline, onPress: () => ref.read(dbProvider).insertWater(LiveClock.read(context).millisecondsSinceEpoch, 500), child: const Text('+500 ml')),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    FButton(
                      variant: .ghost,
                      onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(waterTarget: (s.waterTarget - 250).clamp(250, 5000))),
                      child: const Text('Goal −'),
                    ),
                    const SizedBox(width: 8),
                    Text(settings.hideNumbers ? 'Daily goal' : '${settings.waterTarget} ml goal', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
                    const SizedBox(width: 8),
                    FButton(
                      variant: .ghost,
                      onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(waterTarget: (s.waterTarget + 250).clamp(250, 5000))),
                      child: const Text('Goal +'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (todayMeals.isNotEmpty) ...[
            const SizedBox(height: 18),
            const MicroLabel('Recent meals'),
            const SizedBox(height: 10),
            for (final meal in todayMeals.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: HairlineCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(child: Text(meal.name, style: const TextStyle(fontSize: 15))),
                      if (!settings.hideNumbers)
                        Text('${meal.calories}', style: const TextStyle(color: SnapTokens.meal, fontFeatures: [FontFeature.tabularFigures()])),
                    ],
                  ),
                ),
              ),
          ],
          if (ramadan) ...[
            const SizedBox(height: 12),
            HairlineCard(
              child: Text(PrayerCalc.day(clock, City.byId(settings.cityId)).label, style: const TextStyle(fontSize: 15, fontFeatures: [FontFeature.tabularFigures()])),
            ),
          ],
        ],
      ),
    );
  }

  String _banner(Settings settings) {
    if (settings.gentle && settings.faith) return 'Gentle mode hides numbers. Faith fasting has no points or levels.';
    if (settings.gentle) return 'Gentle mode is on. Calorie numbers stay hidden.';
    return 'Faith fasting is on. No points or levels.';
  }

  bool _canRepair(Settings settings, DateTime clock, List<MealStamp> stamps) {
    if (WeeklyRepair.left(settings.repairWeek, settings.repairsUsed, clock) <= 0) return false;
    final yesterday = DateTime(clock.year, clock.month, clock.day).subtract(const Duration(days: 1));
    final mark = FastingEngine.markDay(
      day: yesterday,
      meals: stamps,
      settings: settings.fasting,
      hideCalorieMiss: settings.hideNumbers,
      repairedDays: settings.repairedDays,
    );
    return mark == DayMark.miss;
  }

  Widget _week(DateTime clock, List<MealStamp> stamps, Settings settings) {
    final start = DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: clock.weekday - 1));
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      key: const Key('week-dots'),
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++)
          Column(
            children: [
              Text(letters[i], style: const TextStyle(color: SnapTokens.label, fontSize: 10)),
              const SizedBox(height: 6),
              _dot(FastingEngine.markDay(day: start.add(Duration(days: i)), meals: stamps, settings: settings.fasting, hideCalorieMiss: settings.hideNumbers, repairedDays: settings.repairedDays)),
            ],
          ),
      ],
    );
  }

  Widget _dot(DayMark mark) {
    final color = switch (mark) {
      DayMark.good => SnapTokens.fasting,
      DayMark.pause => SnapTokens.pause,
      DayMark.miss => SnapTokens.pause,
    };
    return Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
  }
}

class _TodayRing extends ConsumerWidget {
  const _TodayRing();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gentle = ref.watch(settingsProvider.select((s) => s.gentle));
    final fasting = ref.watch(settingsProvider.select((s) => s.fasting));
    return ClockBuilder(
      builder: (context, clock) {
        final status = FastingEngine.status(fasting, clock);
        final elapsed = FastingEngine.elapsedHours(status, clock);
        final stage = FastingEngine.stageAt(elapsed);
        final center = gentle
            ? (status.fastingOff || status.inEatingWindow ? 'Eating' : 'Fasting')
            : (status.nextChange == null ? '—' : FastingEngine.clock(status.nextChange!.difference(clock)));
        final palette = SnapPalette.of(context);
        return GestureDetector(
          onTap: () => context.push('/timer'),
          child: Column(
            children: [
              FastRing(
                progress: status.fastingOff ? 0 : (status.inEatingWindow ? 0 : status.progress),
                elapsedHours: elapsed,
                goalHours: status.targetHours,
                color: status.inEatingWindow ? palette.meal : palette.fasting,
                center: center,
                subtitle: status.fastingOff ? 'Fasting paused' : stage.label,
              ),
              const SizedBox(height: 8),
              const Text('Open timer', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
            ],
          ),
        );
      },
    );
  }
}

class _TodayStage extends ConsumerWidget {
  const _TodayStage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gentle = ref.watch(settingsProvider.select((s) => s.gentle));
    final fasting = ref.watch(settingsProvider.select((s) => s.fasting));
    return ClockBuilder(
      builder: (context, clock) {
        final status = FastingEngine.status(fasting, clock);
        final elapsed = FastingEngine.elapsedHours(status, clock);
        final active = status.inEatingWindow || status.fastingOff ? 0.0 : elapsed;
        final next = status.inEatingWindow || status.fastingOff ? null : FastingEngine.nextStage(elapsed);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MicroLabel('Stage'),
            const SizedBox(height: 10),
            StageTrack(elapsed: active, hideNumbers: gentle),
            if (next != null) ...[
              const SizedBox(height: 8),
              Text(
                gentle ? 'Next  ${next.label}' : 'Next  ${next.label}  in  ${FastingEngine.clock(Duration(minutes: ((next.fromHours - elapsed) * 60).round()))}',
                key: const Key('stage-eta'),
                style: const TextStyle(color: SnapTokens.label, fontSize: 12, fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ],
          ],
        );
      },
    );
  }
}
