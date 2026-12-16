/// Calendar-day keys and one-pass totals. Screens share this instead of
/// scanning the same rows once per day.
class DayKey {
  const DayKey._();

  static int of(DateTime time) =>
      time.year * 10000 + time.month * 100 + time.day;

  static int fromMs(int ms) => of(DateTime.fromMillisecondsSinceEpoch(ms));

  static bool same(int ms, DateTime day) => fromMs(ms) == of(day);

  /// Local midnight. The clock time is dropped so a later walk cannot drift.
  static DateTime date(DateTime time) => DateTime(time.year, time.month, time.day);

  /// Civil days, with the clock time kept. A 24-hour [Duration] is not a
  /// calendar day when daylight saving starts or ends.
  static DateTime shift(DateTime time, int days) => DateTime(
        time.year,
        time.month,
        time.day + days,
        time.hour,
        time.minute,
        time.second,
        time.millisecond,
        time.microsecond,
      );

  /// Midnight, [days] calendar days from [time].
  static DateTime shiftDate(DateTime time, int days) => DateTime(time.year, time.month, time.day + days);

  /// Wall-clock minute of [day]. 12:00 stays 12:00 on a short or long day.
  static DateTime atMinute(DateTime day, int minuteOfDay) {
    final minute = minuteOfDay % 1440;
    final normalized = minute < 0 ? minute + 1440 : minute;
    return DateTime(day.year, day.month, day.day, normalized ~/ 60, normalized % 60);
  }

  /// Civil days from [from] to [to]. Positive when [to] is later.
  static int between(DateTime from, DateTime to) {
    final start = DateTime.utc(from.year, from.month, from.day);
    final end = DateTime.utc(to.year, to.month, to.day);
    return end.difference(start).inDays;
  }

  /// Adds [minutes] on the wall clock, rolling into the next calendar day.
  static DateTime addMinutes(DateTime time, int minutes) => DateTime(
        time.year,
        time.month,
        time.day,
        time.hour,
        time.minute + minutes,
        time.second,
        time.millisecond,
        time.microsecond,
      );

  static List<int> sum(Iterable<({int ms, int value})> rows, DateTime clock, int days) {
    if (days <= 0) return const [];
    final start = shift(DateTime(clock.year, clock.month, clock.day), 1 - days);
    final totals = <int, int>{};
    for (final row in rows) {
      final key = fromMs(row.ms);
      totals[key] = (totals[key] ?? 0) + row.value;
    }
    return [for (var i = 0; i < days; i++) totals[of(shift(start, i))] ?? 0];
  }

  /// Latest value on each day. Later timestamps win.
  static List<int> latest(Iterable<({int ms, int value})> rows, DateTime clock, int days) {
    if (days <= 0) return const [];
    final start = shift(DateTime(clock.year, clock.month, clock.day), 1 - days);
    final at = <int, int>{};
    final value = <int, int>{};
    for (final row in rows) {
      final key = fromMs(row.ms);
      final previous = at[key];
      if (previous == null || row.ms >= previous) {
        at[key] = row.ms;
        value[key] = row.value;
      }
    }
    return [for (var i = 0; i < days; i++) value[of(shift(start, i))] ?? 0];
  }

  /// Totals on the given days, in that order. A day with no rows is 0.
  static List<int> sumOn(
    Iterable<({int ms, int value})> rows,
    List<DateTime> days,
  ) {
    final totals = <int, int>{};
    for (final row in rows) {
      final key = fromMs(row.ms);
      totals[key] = (totals[key] ?? 0) + row.value;
    }
    return [for (final day in days) totals[of(day)] ?? 0];
  }

  /// Latest value on each given day. Later timestamps win. A quiet day is 0.
  static List<int> latestOn(
    Iterable<({int ms, int value})> rows,
    List<DateTime> days,
  ) {
    final at = <int, int>{};
    final value = <int, int>{};
    for (final row in rows) {
      final key = fromMs(row.ms);
      final previous = at[key];
      if (previous == null || row.ms >= previous) {
        at[key] = row.ms;
        value[key] = row.value;
      }
    }
    return [for (final day in days) value[of(day)] ?? 0];
  }
}
