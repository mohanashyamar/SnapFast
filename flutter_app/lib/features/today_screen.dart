import 'package:drift/drift.dart' show Value;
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
    final target = status.calorieTarget;
    final palette = SnapPalette.of(context);
    return FScaffold(
      header: const FHeader(title: Text('Today')),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 120),
        children: [
          Row(
            children: [
              if (!settings.faith) Expanded(child: _week(clock, stamps, settings)),
              const SizedBox(width: 8),
              FButton(
                key: const Key('protocol-open'),
                variant: .outline,
                onPress: () => _protocols(context),
                child: Text(Protocol.of(settings.protocolId).label),
              ),
            ],
          ),
          if (settings.gentle || settings.faith) ...[
            const SizedBox(height: 8),
            Text(_banner(settings), style: const TextStyle(fontSize: 12, height: 1.3, color: SnapTokens.label)),
          ],
          const SizedBox(height: 8),
          HairlineCard(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Expanded(child: _TodayRing()),
                if (!settings.hideNumbers)
                  Expanded(
                    child: FastRing(
                      size: 132,
                      centerSize: 22,
                      ringKey: const Key('calorie-ring'),
                      centerKey: null,
                      progress: target == 0 ? 0 : eaten / target,
                      elapsedHours: 0,
                      goalHours: 1,
                      color: palette.meal,
                      center: '$eaten',
                      subtitle: target == 0 ? 'Calories' : 'of $target',
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _macro('Protein', settings.hideNumbers ? null : '${protein.round()} g', settings.proteinTarget == 0 ? 0 : protein / settings.proteinTarget, SnapTokens.meal),
              const SizedBox(width: 8),
              _macro('Carbs', settings.hideNumbers ? null : '${carbs.round()} g', settings.carbTarget == 0 ? 0 : carbs / settings.carbTarget, SnapTokens.text),
              const SizedBox(width: 8),
              _macro('Fat', settings.hideNumbers ? null : '${fat.round()} g', settings.fatTarget == 0 ? 0 : fat / settings.fatTarget, SnapTokens.fat),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _waterTile(context, ref, settings, drunk)),
              const SizedBox(width: 8),
              Expanded(child: _sideTile(context, ref, settings, clock, stamps, count, ramadan)),
            ],
          ),
          const SizedBox(height: 12),
          const MicroLabel('Today\'s meals'),
          const SizedBox(height: 8),
          if (todayMeals.isEmpty)
            HairlineCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Expanded(child: Text('Nothing logged yet. A photo is one tap away.', style: TextStyle(color: SnapTokens.label, fontSize: 13))),
                  FButton(variant: .outline, onPress: () => context.push('/snap'), child: const Text('Snap')),
                ],
              ),
            ),
          for (final meal in todayMeals.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: HairlineCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
      ),
    );
  }

  Future<void> _protocols(BuildContext context) {
    return showFSheet<void>(
      context: context,
      side: .btt,
      mainAxisMaxRatio: 0.36,
      builder: (sheet) => Consumer(
        builder: (context, ref, _) {
          final settings = ref.watch(settingsProvider);
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: SingleChildScrollView(
              key: const Key('protocol-pills'),
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final protocol in Protocol.all) ...[
                    PillButton(
                      label: protocol.label,
                      selected: settings.protocolId == protocol.id,
                      enabled: FastingEngine.protocolAllowed(protocol, gentleSupport: settings.gentleSupport),
                      onPress: () {
                        ref.read(settingsProvider.notifier).patch((s) => s.copyWith(protocolId: protocol.id));
                        Navigator.of(context).pop();
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _macro(String label, String? detail, double value, Color color) {
    return Expanded(
      child: HairlineCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: SnapTokens.label, fontSize: 11)),
            const SizedBox(height: 4),
            Text(detail ?? 'Logged', style: const TextStyle(fontSize: 13, fontFeatures: [FontFeature.tabularFigures()])),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: SizedBox(
                height: 4,
                child: Stack(
                  children: [
                    const ColoredBox(color: SnapTokens.sheet, child: SizedBox.expand()),
                    FractionallySizedBox(
                      widthFactor: value.clamp(0, 1).toDouble(),
                      child: ColoredBox(color: color),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _waterTile(BuildContext context, WidgetRef ref, Settings settings, int drunk) {
    return HairlineCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MicroLabel('Water'),
          const SizedBox(height: 6),
          Text(settings.hideNumbers ? 'Logged today' : '$drunk / ${settings.waterTarget} ml', style: const TextStyle(fontSize: 13, fontFeatures: [FontFeature.tabularFigures()])),
          const SizedBox(height: 8),
          FButton(
            key: const Key('water-250'),
            variant: .outline,
            onPress: () => ref.read(dbProvider).insertWater(LiveClock.read(context).millisecondsSinceEpoch, 250),
            child: const Text('+250 ml'),
          ),
          const SizedBox(height: 6),
          FButton(
            key: const Key('water-500'),
            variant: .outline,
            onPress: () => ref.read(dbProvider).insertWater(LiveClock.read(context).millisecondsSinceEpoch, 500),
            child: const Text('+500 ml'),
          ),
        ],
      ),
    );
  }

  Widget _sideTile(BuildContext context, WidgetRef ref, Settings settings, DateTime clock, List<MealStamp> stamps, int count, bool ramadan) {
    final times = ramadan ? PrayerCalc.day(clock, City.byId(settings.cityId)).label : null;
    return HairlineCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MicroLabel(ramadan ? 'Suhoor and iftar' : 'Streak'),
          const SizedBox(height: 6),
          if (times != null)
            Text(times, style: const TextStyle(fontSize: 13, height: 1.3, fontFeatures: [FontFeature.tabularFigures()]))
          else if (!settings.hideScores)
            Text('$count day streak', key: const Key('streak-count'), style: const TextStyle(fontSize: 13, fontFeatures: [FontFeature.tabularFigures()]))
          else
            const Text('A quiet count. Numbers stay off.', style: TextStyle(color: SnapTokens.label, fontSize: 12, height: 1.3)),
          if (_canRepair(settings, clock, stamps)) ...[
            const SizedBox(height: 8),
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
              const SizedBox(height: 4),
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
    return Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
  }
}

class _TodayRing extends ConsumerWidget {
  const _TodayRing();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gentle = ref.watch(settingsProvider.select((s) => s.gentle));
    final pregnant = ref.watch(settingsProvider.select((s) => s.pregnant));
    final fasting = ref.watch(settingsProvider.select((s) => s.fasting));
    final startMs = ref.watch(settingsProvider.select((s) => s.activeFastStartMs));
    final protocolId = ref.watch(settingsProvider.select((s) => s.protocolId));
    return ClockBuilder(
      builder: (context, clock) {
        final status = FastingEngine.status(fasting, clock);
        final elapsed = FastingEngine.elapsedHours(status, clock);
        final stage = FastingEngine.stageAt(status.inEatingWindow || status.fastingOff ? 0 : elapsed);
        final center = gentle
            ? (status.fastingOff || status.inEatingWindow ? 'Eating' : 'Fasting')
            : (status.nextChange == null ? '—' : FastingEngine.clock(status.nextChange!.difference(clock)));
        final palette = SnapPalette.of(context);
        return Column(
          children: [
            GestureDetector(
              onTap: () => context.push('/timer'),
              child: FastRing(
                size: 132,
                centerSize: 22,
                progress: status.fastingOff ? 0 : (status.inEatingWindow ? 0 : status.progress),
                elapsedHours: elapsed,
                goalHours: status.targetHours,
                color: status.inEatingWindow ? palette.meal : palette.fasting,
                center: center,
                subtitle: status.fastingOff ? 'Paused' : stage.label,
              ),
            ),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => context.push('/timer'),
              child: const Text('Open timer', style: TextStyle(color: SnapTokens.label, fontSize: 11)),
            ),
            const SizedBox(height: 6),
            if (pregnant)
              const Text('Fasting is off.', style: TextStyle(color: SnapTokens.label, fontSize: 11))
            else if (status.manualFast)
              FButton(
                variant: .outline,
                onPress: () async {
                  final now = LiveClock.read(context);
                  await ref.read(dbProvider).insertFast(FastRowsCompanion.insert(
                        startMs: startMs,
                        endMs: Value(now.millisecondsSinceEpoch),
                        targetHours: status.targetHours,
                        protocolId: protocolId,
                      ));
                  if (!context.mounted) return;
                  await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: 0));
                },
                child: const Text('End fast'),
              )
            else
              FButton(
                onPress: () {
                  final now = LiveClock.read(context);
                  ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: now.millisecondsSinceEpoch));
                },
                child: const Text('Start fast'),
              ),
          ],
        );
      },
    );
  }
}
