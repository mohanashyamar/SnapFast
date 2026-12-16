import 'day.dart';

/// Turns the personalization answers into a starting protocol and eating window.
class QuizPlanner {
  const QuizPlanner._();

  static String protocolFor(String experience) => switch (experience) {
        'regular' => '16:8',
        'some' => '14:10',
        _ => '12:12',
      };

  static int eatingStart({required String experience, required String mainMeal, required int wakeMinute}) {
    final fast = switch (experience) {
      'regular' => 16,
      'some' => 14,
      _ => 12,
    };
    final window = 24 - fast;
    final raw = switch (mainMeal) {
      'breakfast' => wakeMinute + 60,
      'dinner' => 20 * 60 + 30 - window * 60,
      _ => wakeMinute + 3 * 60 < 11 * 60 ? 11 * 60 : wakeMinute + 3 * 60,
    };
    final snapped = (raw ~/ 30) * 30;
    return snapped < 0 ? snapped + 1440 : snapped % 1440;
  }
}

/// One free repair each week. It keeps a missed day. It is never sold.
class WeeklyRepair {
  const WeeklyRepair._();

  static int ymd(DateTime day) => day.year * 10000 + day.month * 100 + day.day;

  static int weekStart(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    return ymd(DayKey.shiftDate(date, -(date.weekday - 1)));
  }

  static int left(int repairWeek, int repairsUsed, DateTime today) {
    if (repairWeek == weekStart(today)) return (1 - repairsUsed).clamp(0, 1);
    return 1;
  }
}
