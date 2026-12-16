import '../data/db.dart';
import 'day.dart';

/// Standard-mode weekly figures. Gentle and faith never render these lines.
class WeekDigest {
  const WeekDigest._();

  static List<String> summarize({
    required List<MealRow> meals,
    required List<FastRow> fasts,
    required List<WaterRow> water,
    required DateTime clock,
    required int days,
    required int waterTarget,
  }) {
    final span = days < 1 ? 1 : days;
    // Civil days, not 24-hour steps. A fall-back day is 25 hours, and the last hour stays inside.
    final midnight = DateTime(clock.year, clock.month, clock.day);
    final start = DayKey.shift(midnight, 1 - span);
    final end = DayKey.shift(midnight, 1);
    bool inside(int ms) => ms >= start.millisecondsSinceEpoch && ms < end.millisecondsSinceEpoch;

    final finished = [
      for (final fast in fasts)
        if (fast.endMs != null && inside(fast.startMs)) (fast.endMs! - fast.startMs) / 3600000,
    ];
    final average = finished.isEmpty ? 0.0 : finished.reduce((a, b) => a + b) / finished.length;
    final fastLine = finished.isEmpty
        ? 'No finished fast in this window.'
        : 'Average fast ${average.toStringAsFixed(1)} h across ${finished.length} ${finished.length == 1 ? 'fast' : 'fasts'}.';

    final byDay = <int, int>{};
    for (final drop in water) {
      if (!inside(drop.timestamp)) continue;
      final day = DateTime.fromMillisecondsSinceEpoch(drop.timestamp);
      final key = day.year * 10000 + day.month * 100 + day.day;
      byDay[key] = (byDay[key] ?? 0) + drop.ml;
    }
    final met = waterTarget <= 0 ? 0 : byDay.values.where((ml) => ml >= waterTarget).length;
    final waterLine = waterTarget <= 0 ? 'Water goal is not set.' : 'Water goal met on $met of $span days.';

    var protein = 0.0;
    var carbs = 0.0;
    var fat = 0.0;
    var mealCount = 0;
    for (final meal in meals) {
      if (!inside(meal.timestamp)) continue;
      protein += meal.proteinG;
      carbs += meal.carbsG;
      fat += meal.fatG;
      mealCount++;
    }
    final macroLine = mealCount == 0
        ? 'No meals in this window.'
        : 'Protein ${(protein / span).round()} g, carbs ${(carbs / span).round()} g, fat ${(fat / span).round()} g a day.';

    return [fastLine, waterLine, macroLine];
  }
}
