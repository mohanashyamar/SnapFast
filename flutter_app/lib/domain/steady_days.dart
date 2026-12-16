import 'day.dart';
import 'fasting.dart';

/// Kept days that never drop, plus one quiet rest day each week.
///
/// A kept day is a day the fast was kept. The first missed day in a
/// Monday-start week is covered as a rest. It does not add a day and it
/// does not take one away. A second miss in that week stays a miss. The
/// total stays. Rest mode holds the current run where it is.
class SteadyDays {
  const SteadyDays._();

  static int weekId(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    final monday = DayKey.shift(date, 1 - date.weekday);
    return monday.year * 10000 + monday.month * 100 + monday.day;
  }

  /// The first miss in each week becomes a rest. Later misses stay misses.
  static List<DayMark> cover({
    required List<DateTime> days,
    required List<DayMark> marks,
  }) {
    final result = List<DayMark>.from(marks);
    final order = [for (var i = 0; i < days.length && i < marks.length; i++) i]
      ..sort(
        (a, b) => DateTime(
          days[a].year,
          days[a].month,
          days[a].day,
        ).compareTo(DateTime(days[b].year, days[b].month, days[b].day)),
      );
    final used = <int>{};
    for (final i in order) {
      if (marks[i] != DayMark.miss) continue;
      if (used.add(weekId(days[i]))) result[i] = DayMark.pause;
    }
    return result;
  }

  static bool coveredAny(List<DayMark> raw, List<DayMark> covered) {
    for (var i = 0; i < raw.length && i < covered.length; i++) {
      if (raw[i] == DayMark.miss && covered[i] == DayMark.pause) return true;
    }
    return false;
  }

  static DayMark mark({
    required DateTime day,
    required List<MealStamp> meals,
    required FastingInput settings,
    required bool hideCalorieMiss,
    Set<DateTime> restDays = const {},
    Set<int> repairedDays = const {},
    DateTime? now,
  }) {
    final date = DateTime(day.year, day.month, day.day);
    final monday = DayKey.shift(date, 1 - date.weekday);
    final days = [for (var i = 0; i < 7; i++) DayKey.shift(monday, i)];
    final raw = [
      for (final d in days)
        FastingEngine.markDay(
          day: d,
          meals: meals,
          settings: settings,
          hideCalorieMiss: hideCalorieMiss,
          restDays: restDays,
          repairedDays: repairedDays,
          now: now,
        ),
    ];
    return cover(days: days, marks: raw)[date.weekday - 1];
  }

  /// Every kept day from the first log through today. A miss does not lower it.
  static int total({
    required List<MealStamp> meals,
    required FastingInput settings,
    required bool hideCalorieMiss,
    required DateTime today,
    required Set<int> repairedDays,
    Set<DateTime> restDays = const {},
  }) {
    final end = DateTime(today.year, today.month, today.day);
    DateTime? start;
    void consider(DateTime day) {
      final date = DateTime(day.year, day.month, day.day);
      if (date.isAfter(end)) return;
      if (start == null || date.isBefore(start!)) start = date;
    }

    for (final meal in meals) {
      consider(DateTime.fromMillisecondsSinceEpoch(meal.timestampMs));
    }
    for (final ymd in repairedDays) {
      consider(DateTime(ymd ~/ 10000, (ymd ~/ 100) % 100, ymd % 100));
    }
    final from = start;
    if (from == null) return 0;
    var count = 0;
    for (var day = from; !day.isAfter(end); day = DayKey.shift(day, 1)) {
      final mark = FastingEngine.markDay(
        day: day,
        meals: meals,
        settings: settings,
        hideCalorieMiss: hideCalorieMiss,
        restDays: restDays,
        repairedDays: repairedDays,
        now: today,
      );
      if (mark == DayMark.good) count++;
    }
    return count;
  }

  /// Raw and covered marks from the first log through today.
  static ({List<DayMark> raw, List<DayMark> covered}) chronicle({
    required List<MealStamp> meals,
    required FastingInput settings,
    required bool hideCalorieMiss,
    required DateTime today,
    required Set<int> repairedDays,
    Set<DateTime> restDays = const {},
  }) {
    final end = DateTime(today.year, today.month, today.day);
    DateTime? start;
    void consider(DateTime day) {
      final date = DateTime(day.year, day.month, day.day);
      if (date.isAfter(end)) return;
      if (start == null || date.isBefore(start!)) start = date;
    }

    for (final meal in meals) {
      consider(DateTime.fromMillisecondsSinceEpoch(meal.timestampMs));
    }
    for (final ymd in repairedDays) {
      consider(DateTime(ymd ~/ 10000, (ymd ~/ 100) % 100, ymd % 100));
    }
    final from = start;
    if (from == null) {
      return (raw: const <DayMark>[], covered: const <DayMark>[]);
    }
    final days = <DateTime>[];
    for (var day = from; !day.isAfter(end); day = DayKey.shift(day, 1)) {
      days.add(day);
    }
    final raw = [
      for (final day in days)
        FastingEngine.markDay(
          day: day,
          meals: meals,
          settings: settings,
          hideCalorieMiss: hideCalorieMiss,
          restDays: restDays,
          repairedDays: repairedDays,
          now: today,
        ),
    ];
    return (raw: raw, covered: cover(days: days, marks: raw));
  }

  /// Kept days in a row. One covered rest does not end it. A second miss does.
  /// [frozen] is rest mode: today neither adds nor ends the run.
  static int run({
    required List<MealStamp> meals,
    required FastingInput settings,
    required bool hideCalorieMiss,
    required DateTime today,
    required Set<int> repairedDays,
    Set<DateTime> restDays = const {},
    bool frozen = false,
  }) {
    final end = DateTime(today.year, today.month, today.day);
    final days = [for (var i = 120; i >= 0; i--) DayKey.shift(end, -i)];
    final raw = [
      for (final day in days)
        FastingEngine.markDay(
          day: day,
          meals: meals,
          settings: settings,
          hideCalorieMiss: hideCalorieMiss,
          restDays: restDays,
          repairedDays: repairedDays,
          now: today,
        ),
    ];
    final covered = cover(days: days, marks: raw);
    var index = covered.length - 1;
    if (frozen || covered[index] == DayMark.empty || covered[index] == DayMark.upcoming) {
      index--;
    }
    var count = 0;
    for (; index >= 0; index--) {
      switch (covered[index]) {
        case DayMark.good:
          count++;
        case DayMark.miss:
          return count;
        case DayMark.pause:
        case DayMark.empty:
        case DayMark.upcoming:
          break;
      }
    }
    return count;
  }
}

/// Humble lines for the steady-days strip. No loss language.
class SteadyCopy {
  const SteadyCopy._();

  static const title = 'Steady days';
  static const rest = 'A rest day. Your days are safe.';
  static const shapes = 'Steady days, shown as shapes.';
}
