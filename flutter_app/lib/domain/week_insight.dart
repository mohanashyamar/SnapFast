import 'day.dart';

/// One humble observation from the person's own check-ins and meal times.
/// It describes a pattern. It does not give medical advice.
class WeekInsight {
  const WeekInsight._();

  static const afterHour = 13;
  static const minSide = 2;
  static const minGap = 0.6;

  static String line({
    required List<({int atMs, int level})> notes,
    required List<int> mealTimes,
    required bool gentle,
    required bool faith,
    required DateTime clock,
  }) {
    final calm = gentle || faith;
    if (notes.isEmpty) {
      return 'A check-in after a fast or a meal can show a quiet pattern here, when you want one.';
    }
    // Civil days, not 24-hour steps. A fall-back day is 25 hours, and the last hour stays inside.
    final midnight = DateTime(clock.year, clock.month, clock.day);
    final start = DayKey.shift(midnight, -27);
    final end = DayKey.shift(midnight, 1);
    bool inside(int ms) {
      final at = DateTime.fromMillisecondsSinceEpoch(ms);
      return !at.isBefore(start) && at.isBefore(end);
    }

    final levels = <int, List<int>>{};
    for (final note in notes) {
      if (!inside(note.atMs) || note.level < 1) continue;
      final day = _key(DateTime.fromMillisecondsSinceEpoch(note.atMs));
      levels.putIfAbsent(day, () => []).add(note.level.clamp(1, 5));
    }
    final firstMeal = <int, DateTime>{};
    for (final ms in mealTimes) {
      if (!inside(ms)) continue;
      final at = DateTime.fromMillisecondsSinceEpoch(ms);
      final day = _key(at);
      final previous = firstMeal[day];
      if (previous == null || at.isBefore(previous)) firstMeal[day] = at;
    }

    final later = <double>[];
    final earlier = <double>[];
    for (final day in levels.keys) {
      final meal = firstMeal[day];
      if (meal == null) continue;
      final mean = levels[day]!.reduce((a, b) => a + b) / levels[day]!.length;
      if (meal.hour >= afterHour) {
        later.add(mean);
      } else {
        earlier.add(mean);
      }
    }
    if (later.length >= minSide && earlier.length >= minSide) {
      final laterMean = later.reduce((a, b) => a + b) / later.length;
      final earlierMean = earlier.reduce((a, b) => a + b) / earlier.length;
      if (laterMean >= earlierMean + minGap) {
        return calm
            ? 'You tend to feel more energetic on days you open the window later.'
            : 'You tend to feel more energetic on days you break your fast after 1 PM.';
      }
      if (earlierMean >= laterMean + minGap) {
        return calm
            ? 'You tend to feel more energetic on days you open the window earlier.'
            : 'You tend to feel more energetic on days you break your fast earlier in the day.';
      }
    }
    if (notes.where((note) => inside(note.atMs)).length < 4) {
      return 'A few more check-ins will show a quiet pattern, when you want one.';
    }
    return 'No clear pattern yet. These notes stay a quiet record.';
  }

  static int _key(DateTime day) => day.year * 10000 + day.month * 100 + day.day;
}

class CheckFaces {
  const CheckFaces._();

  static const words = ['Restful', 'Quiet', 'Steady', 'Bright', 'Lively'];

  static String word(int level) {
    final index = level.clamp(1, 5) - 1;
    return words[index];
  }
}
