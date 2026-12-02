import '../data/db.dart';
import '../data/settings.dart';
import '../domain/day.dart';
import '../domain/fasting.dart';
import 'wear.dart';

/// One place for the watch payload so the host and the settings button stay in step.
WearPayload wearPayloadFor({
  required Settings settings,
  required List<MealRow> meals,
  required List<WaterRow> water,
  required DateTime now,
}) {
  final day = DayKey.of(now);
  final kcal = meals.where((meal) => DayKey.fromMs(meal.timestamp) == day).fold<int>(0, (sum, meal) => sum + meal.calories);
  final ml = water.where((row) => DayKey.fromMs(row.timestamp) == day).fold<int>(0, (sum, row) => sum + row.ml);
  final stamps = [for (final meal in meals) MealStamp(timestampMs: meal.timestamp, calories: meal.calories, withinWindow: meal.withinWindow)];
  final status = FastingEngine.status(settings.fasting, now);
  return WearPayload(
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
  );
}
