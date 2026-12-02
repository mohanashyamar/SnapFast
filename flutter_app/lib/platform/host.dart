import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db.dart';
import '../data/settings.dart';
import '../domain/fasting.dart';
import '../domain/prayer.dart';
import '../state/providers.dart';
import 'reminders.dart';
import 'wear.dart';

/// Keeps OS reminders and the watch in step with the saved fast.
class PlatformHost extends ConsumerStatefulWidget {
  const PlatformHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PlatformHost> createState() => _PlatformHostState();
}

class _PlatformHostState extends ConsumerState<PlatformHost> {
  @override
  void initState() {
    super.initState();
    ref.read(wearGatewayProvider).listen(_onWear);
  }

  Future<void> _onWear(String raw) async {
    final action = WearActions.parse(raw);
    final settings = ref.read(settingsProvider);
    final db = ref.read(dbProvider);
    final now = DateTime.now();
    switch (action) {
      case WearAction.start:
        await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: now.millisecondsSinceEpoch));
      case WearAction.end:
        if (settings.activeFastStartMs > 0) {
          await db.insertFast(FastRowsCompanion.insert(
            startMs: settings.activeFastStartMs,
            endMs: Value(now.millisecondsSinceEpoch),
            targetHours: FastingEngine.manualTargetHours(settings.fasting),
            protocolId: settings.protocolId,
          ));
        }
        await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(activeFastStartMs: 0));
      case WearAction.water:
        await db.insertWater(now.millisecondsSinceEpoch, 250);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsProvider, (previous, next) {
      if (previous != null && _samePlan(previous, next)) return;
      _refresh(next);
    });
    return widget.child;
  }

  bool _samePlan(Settings a, Settings b) =>
      a.remindersOn == b.remindersOn &&
      a.hydrationReminders == b.hydrationReminders &&
      a.ramadanMode == b.ramadanMode &&
      a.cityId == b.cityId &&
      a.observances.length == b.observances.length &&
      a.eatingStartMinute == b.eatingStartMinute &&
      a.protocolId == b.protocolId &&
      a.customFastHours == b.customFastHours &&
      a.gentleSupport == b.gentleSupport &&
      a.activeFastStartMs == b.activeFastStartMs &&
      a.calorieTarget == b.calorieTarget &&
      a.waterTarget == b.waterTarget &&
      a.pregnant == b.pregnant;

  Future<void> _refresh(Settings settings) async {
    final now = DateTime.now();
    final ramadan = Hijri.isRamadan(now, settings.ramadanMode) || settings.observances.contains('ramadan');
    final times = ramadan ? PrayerCalc.day(now, City.byId(settings.cityId)) : null;
    final plan = ReminderPlanner.plan(
      now: now,
      remindersOn: settings.remindersOn,
      eatingStartMinute: settings.eatingStartMinute,
      fastHours: FastingEngine.fastHours(settings.fasting),
      activeFastStartMs: settings.activeFastStartMs,
      targetHours: FastingEngine.manualTargetHours(settings.fasting),
      hydration: settings.hydrationReminders,
      ramadan: ramadan,
      suhoorAt: times?.suhoorEnds,
      iftarAt: times?.iftar,
    );
    await ref.read(notificationGatewayProvider).replace(plan);
    final meals = ref.read(mealsProvider).value ?? const <MealRow>[];
    final water = ref.read(waterProvider).value ?? const <WaterRow>[];
    final today = DateTime(now.year, now.month, now.day);
    final kcal = meals.where((m) => DateTime.fromMillisecondsSinceEpoch(m.timestamp).isAfter(today.subtract(const Duration(seconds: 1)))).fold<int>(0, (sum, m) => sum + m.calories);
    final ml = water.where((w) => DateTime.fromMillisecondsSinceEpoch(w.timestamp).isAfter(today.subtract(const Duration(seconds: 1)))).fold<int>(0, (sum, w) => sum + w.ml);
    final stamps = [for (final m in meals) MealStamp(timestampMs: m.timestamp, calories: m.calories, withinWindow: m.withinWindow)];
    final status = FastingEngine.status(settings.fasting, now);
    await ref.read(wearGatewayProvider).push(WearPayload(
          activeStart: settings.activeFastStartMs,
          targetH: FastingEngine.manualTargetHours(settings.fasting),
          fastH: FastingEngine.fastHours(settings.fasting),
          eatStartMin: settings.eatingStartMinute,
          protocol: settings.protocolId,
          inWindow: status.inEatingWindow,
          at: now.millisecondsSinceEpoch,
          streak: FastingEngine.streak(meals: stamps, settings: settings.fasting, hideCalorieMiss: settings.hideNumbers, today: now),
          kcal: kcal,
          kcalTarget: settings.calorieTarget,
          waterMl: ml,
          waterTarget: settings.waterTarget,
        ));
  }
}
