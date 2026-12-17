import 'prayer.dart';

/// A plain fasting calendar. Names stay neutral. Nothing here is a ruling.
///
/// Lunar days use a mean moon, so a local calendar can differ by a day.
/// The spring span follows the Western computus. Ramadan uses the civil Hijri month.
class ObservanceCalendar {
  const ObservanceCalendar._();

  static const note = 'Dates follow a common civil pattern. A local calendar can differ by a day. This is not a ruling.';
  static const offLine = 'Patterns stay off until you choose one.';
  static const quietToday = 'No fasting pattern today.';
  static const fitLabel = 'Fits the pattern';

  static const catalog = <FastPattern>[
    FastPattern(id: 'ramadan', name: 'Ramadan', detail: 'Suhoor and iftar stay as text.'),
    FastPattern(id: 'nine-night', name: 'Nine nights', detail: 'Nine nights, twice in a year.', marksMeals: true),
    FastPattern(id: 'eleventh', name: 'Eleventh day', detail: 'A lunar day, about twice a month.', marksMeals: true),
    FastPattern(id: 'spring-long', name: 'Spring observance', detail: 'A long stretch in spring.'),
  ];

  static const _epoch = 2451550.2597;
  static const _synodic = 29.530588853;

  static List<FastPattern> active(DateTime day, Set<String> chosen) {
    if (chosen.isEmpty) return const [];
    final date = DateTime(day.year, day.month, day.day);
    return [
      for (final pattern in catalog)
        if (chosen.contains(pattern.id) && _on(pattern.id, date)) pattern,
    ];
  }

  static bool fitsMeal(Set<String> tags, DateTime day, Set<String> chosen) {
    if (!tags.contains('vrat')) return false;
    return active(day, chosen).any((pattern) => pattern.marksMeals);
  }

  static String line(
    DateTime day,
    Set<String> chosen, {
    required bool gentle,
    String? suhoor,
    String? iftar,
  }) {
    if (chosen.isEmpty) return offLine;
    final today = active(day, chosen);
    if (today.isEmpty) return quietToday;
    final names = today.map((pattern) => pattern.name).join(', ');
    final marks = today.any((pattern) => pattern.marksMeals);
    final base = marks ? '$names. A fasting pattern is on today. Meals that fit it are marked in search.' : '$names. A fasting pattern is on today.';
    final showClock = !gentle && today.any((pattern) => pattern.id == 'ramadan') && suhoor != null && iftar != null;
    if (!showClock) return base;
    return '$base Suhoor $suhoor. Iftar $iftar.';
  }

  static bool _on(String id, DateTime day) => switch (id) {
        'ramadan' => Hijri.month(day) == 9,
        'nine-night' => _nineNights(day),
        'eleventh' => _tithi(day) == 11 || _tithi(day) == 26,
        'spring-long' => _spring(day),
        _ => false,
      };

  static bool _nineNights(DateTime day) {
    final spring = _firstTithi(DateTime(day.year, 3, 1), DateTime(day.year, 4, 11), 1);
    final autumn = _firstTithi(DateTime(day.year, 9, 15), DateTime(day.year, 10, 25), 1);
    return _inSpan(day, spring) || _inSpan(day, autumn);
  }

  static bool _inSpan(DateTime day, DateTime? start) {
    if (start == null) return false;
    final end = start.add(const Duration(days: 8));
    return !day.isBefore(start) && !day.isAfter(end);
  }

  static DateTime? _firstTithi(DateTime from, DateTime until, int wanted) {
    for (var day = from; day.isBefore(until); day = day.add(const Duration(days: 1))) {
      if (_tithi(day) == wanted) return day;
    }
    return null;
  }

  static bool _spring(DateTime day) {
    final sunday = _easter(day.year);
    final open = DateTime(sunday.year, sunday.month, sunday.day).subtract(const Duration(days: 46));
    final close = DateTime(sunday.year, sunday.month, sunday.day).subtract(const Duration(days: 1));
    return !day.isBefore(open) && !day.isAfter(close);
  }

  /// Gregorian computus. The span is the 46 days before that Sunday, ending the day before it.
  static DateTime _easter(int year) {
    final a = year % 19;
    final b = year ~/ 100;
    final c = year % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = ((h + l - 7 * m + 114) % 31) + 1;
    return DateTime(year, month, day);
  }

  /// Mean moon, read at 0h UTC. Tithi 1 is the first day, 11 and 26 the eleventh days.
  static int _tithi(DateTime day) {
    final noon = _julian(day) - 0.5;
    final age = (noon - _epoch) % _synodic;
    final index = (age / _synodic * 30).floor() + 1;
    if (index < 1) return 1;
    if (index > 30) return 30;
    return index;
  }

  static int _julian(DateTime day) {
    final a = (14 - day.month) ~/ 12;
    final y = day.year + 4800 - a;
    final m = day.month + 12 * a - 3;
    return day.day + (153 * m + 2) ~/ 5 + 365 * y + y ~/ 4 - y ~/ 100 + y ~/ 400 - 32045;
  }
}

class FastPattern {
  const FastPattern({required this.id, required this.name, required this.detail, this.marksMeals = false});

  final String id;
  final String name;
  final String detail;
  final bool marksMeals;
}

/// Clock text for a sun time. Gentle callers should not ask for this.
String observanceClock(DateTime time) {
  final h = time.hour.toString().padLeft(2, '0');
  final m = time.minute.toString().padLeft(2, '0');
  return '$h:$m';
}
