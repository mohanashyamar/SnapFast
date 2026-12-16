import '../data/db.dart';
import '../data/settings.dart';
import '../domain/day.dart';
import '../domain/fasting.dart';
import '../domain/platform_guidance.dart';
import '../domain/rhythm_plan.dart';
import 'wear.dart';

/// One place for the watch payload so the host and the settings button stay in step.
WearPayload wearPayloadFor({
  required Settings settings,
  required List<MealRow> meals,
  required List<WaterRow> water,
  required DateTime now,
}) {
  final day = DayKey.of(now);
  final kcal = meals
      .where((meal) => DayKey.fromMs(meal.timestamp) == day)
      .fold<int>(0, (sum, meal) => sum + meal.calories);
  final ml = water
      .where((row) => DayKey.fromMs(row.timestamp) == day)
      .fold<int>(0, (sum, row) => sum + row.ml);
  final stamps = [
    for (final meal in meals)
      MealStamp(
        timestampMs: meal.timestamp,
        calories: meal.calories,
        withinWindow: meal.withinWindow,
      ),
  ];
  final status = FastingEngine.status(settings.fasting, now);
  final calm = settings.hideScores;
  return WearPayload(
    activeStart: settings.activeFastStartMs,
    targetH: FastingEngine.manualTargetHours(settings.fasting),
    fastH: FastingEngine.fastHours(settings.fasting),
    eatStartMin: settings.eatingStartMinute,
    protocol: settings.protocolId,
    inWindow: status.inEatingWindow,
    at: now.millisecondsSinceEpoch,
    streak: calm
        ? 0
        : FastingEngine.streak(
            meals: stamps,
            settings: settings.fasting,
            hideCalorieMiss: settings.hideNumbers,
            today: now,
            restDays: RhythmPlan.dates(settings.restDays),
            repairedDays: settings.repairedDays,
          ),
    kcal: calm ? 0 : kcal,
    kcalTarget: calm ? 0 : settings.calorieTarget,
    waterMl: calm ? 0 : ml,
    waterTarget: calm ? 0 : settings.waterTarget,
    calm: calm,
    line: PlatformGuidance.widgetLine(
      calm: calm,
      inWindow: status.inEatingWindow,
      protocol: settings.protocolId,
      progress: status.progress,
    ),
  );
}
