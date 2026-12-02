/// Calendar-day keys and one-pass totals. Screens share this instead of
/// scanning the same rows once per day.
class DayKey {
  const DayKey._();

  static int of(DateTime time) => time.year * 10000 + time.month * 100 + time.day;

  static int fromMs(int ms) => of(DateTime.fromMillisecondsSinceEpoch(ms));

  static bool same(int ms, DateTime day) => fromMs(ms) == of(day);

  static List<int> sum(Iterable<({int ms, int value})> rows, DateTime clock, int days) {
    final start = DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: days - 1));
    final totals = <int, int>{};
    for (final row in rows) {
      final key = fromMs(row.ms);
      totals[key] = (totals[key] ?? 0) + row.value;
    }
    return [for (var i = 0; i < days; i++) totals[of(start.add(Duration(days: i)))] ?? 0];
  }

  /// Latest value on each day. Later timestamps win.
  static List<int> latest(Iterable<({int ms, int value})> rows, DateTime clock, int days) {
    final start = DateTime(clock.year, clock.month, clock.day).subtract(Duration(days: days - 1));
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
    return [for (var i = 0; i < days; i++) value[of(start.add(Duration(days: i)))] ?? 0];
  }
}
