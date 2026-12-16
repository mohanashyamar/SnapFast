import 'dart:convert';

import 'export.dart';
import 'fasting.dart';
import 'pebbles.dart';
import 'steady_days.dart';

/// One optional look at a week. Stored on this phone, inside settings.
class WeekReflection {
  const WeekReflection({
    required this.weekKey,
    required this.good,
    required this.hard,
    required this.intention,
    required this.note,
  });

  /// Monday of the week, `yyyy-MM-dd`, the same key as [WeeklyNote].
  final String weekKey;
  final String good;
  final String hard;
  final String intention;
  final String note;
}

/// One day on the week strip. Open stays slate. Nothing here is red.
enum WeekDot { kept, rest, open }

/// A counted line. [quiet] is a zero. The screen paints that slate, never red.
class GlanceLine {
  const GlanceLine({required this.id, required this.label, required this.value, required this.quiet});

  final String id;
  final String label;
  final String value;
  final bool quiet;
}

/// Kept days, rest, fasts on plan, snaps, and water days for the calendar week.
class WeekGlance {
  const WeekGlance({
    required this.kept,
    required this.rest,
    required this.plansMet,
    required this.meals,
    required this.waterDays,
    required this.span,
    this.dots = const [],
  });

  final int kept;
  final int rest;
  final int plansMet;
  final int meals;
  final int waterDays;

  /// Monday through Sunday. Missing marks read as open.
  final List<WeekDot> dots;

  /// Days of this week that have already arrived, including today.
  final int span;

  List<GlanceLine> lines({required bool gentle}) {
    String days(int n, {required bool keptDays}) {
      if (!gentle) return '$n';
      if (keptDays) return n <= 0 ? 'A quiet stretch' : 'A steady week';
      if (n <= 0) return 'none';
      if (span > 0 && n >= span) return 'every day';
      if (span > 0 && n * 10 >= span * 7) return 'most days';
      if (n <= 2) return 'a few';
      return 'some days';
    }

    String times(int n) {
      if (!gentle) return '$n';
      if (n <= 0) return 'none';
      if (n <= 2) return 'a few';
      if (n <= 5) return 'a handful';
      return 'many';
    }

    return [
      GlanceLine(id: 'kept', label: 'Kept days', value: days(kept, keptDays: true), quiet: kept == 0),
      GlanceLine(id: 'rest', label: 'Rest days', value: days(rest, keptDays: false), quiet: rest == 0),
      GlanceLine(id: 'plans', label: 'Fasts on plan', value: times(plansMet), quiet: plansMet == 0),
      GlanceLine(id: 'meals', label: 'Meals snapped', value: times(meals), quiet: meals == 0),
      GlanceLine(id: 'water', label: 'Water days', value: days(waterDays, keptDays: false), quiet: waterDays == 0),
    ];
  }

  static WeekGlance compute({
    required DateTime clock,
    required List<MealStamp> meals,
    required List<({int startMs, int? endMs, int targetHours})> fasts,
    required List<({int timestamp, int ml})> water,
    required FastingInput fasting,
    required bool hideCalorieMiss,
    required Set<DateTime> restDays,
    required Set<int> repairedDays,
    required int waterTarget,
  }) {
    final days = FastingEngine.calendarWeek(clock);
    final today = DateTime(clock.year, clock.month, clock.day);
    final raw = [
      for (final day in days)
        FastingEngine.markDay(
          day: day,
          meals: meals,
          settings: fasting,
          hideCalorieMiss: hideCalorieMiss,
          restDays: restDays,
          repairedDays: repairedDays,
          now: clock,
        ),
    ];
    final covered = SteadyDays.cover(days: days, marks: raw);
    var kept = 0;
    var rest = 0;
    var span = 0;
    for (var i = 0; i < days.length; i++) {
      if (days[i].isAfter(today)) continue;
      span++;
      if (covered[i] == DayMark.good) kept++;
      if (covered[i] == DayMark.pause) rest++;
    }
    final startMs = days.first.millisecondsSinceEpoch;
    final endMs = DateTime(today.year, today.month, today.day + 1).millisecondsSinceEpoch;
    bool inside(int ms) => ms >= startMs && ms < endMs;
    final byDay = <int, int>{};
    for (final drop in water) {
      if (!inside(drop.timestamp)) continue;
      final day = DateTime.fromMillisecondsSinceEpoch(drop.timestamp);
      final key = day.year * 10000 + day.month * 100 + day.day;
      byDay[key] = (byDay[key] ?? 0) + drop.ml;
    }
    final waterDays = waterTarget <= 0 ? 0 : byDay.values.where((ml) => ml >= waterTarget).length;
    return WeekGlance(
      kept: kept,
      rest: rest,
      plansMet: PebbleBook.plansKept([for (final fast in fasts) if (inside(fast.startMs)) fast]),
      meals: meals.where((meal) => inside(meal.timestampMs)).length,
      waterDays: waterDays,
      span: span,
      dots: [
        for (final mark in covered)
          switch (mark) {
            DayMark.good => WeekDot.kept,
            DayMark.pause => WeekDot.rest,
            _ => WeekDot.open,
          },
      ],
    );
  }
}

/// Weekly look-backs in the settings `reflection` string.
///
/// The blob is one `looks:` row, so the older journal note rows stay put.
/// A chosen evening by itself does not count as a saved reflection.
class WeekReflectionBook {
  const WeekReflectionBook._();

  static const eveningHour = 18;
  static const maxKept = 24;
  static const noteLimit = 280;

  static const goodChips = ['Sleep', 'Water', 'Meals', 'A walk', 'Quiet', 'People'];
  static const hardChips = ['Hunger', 'Schedule', 'Sleep', 'Company', 'Nothing much'];
  static const intentionChips = ['One window', 'More water', 'A rest day', 'One snap', 'Go gently'];

  static const _legacy = r'^\d{4}-\d{2}-\d{2}:\d+:\d+:\d+$';
  static final _legacyRow = RegExp(_legacy);
  static final _weekKey = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static int weekdayOf(String raw) => _read(raw).day;

  static List<WeekReflection> entries(String raw) => List.unmodifiable(_read(raw).entries);

  /// True when a look-back, or the older journal note, is already stored.
  static bool earned(String raw) {
    if (_read(raw).entries.isNotEmpty) return true;
    return raw.split(';').any(_legacyRow.hasMatch);
  }

  static bool hasWeek(String raw, String weekKey) => entries(raw).any((entry) => entry.weekKey == weekKey);

  static String weekKeyFor(DateTime day) => WeeklyNote.weekKey(day);

  static String eveningName(int weekday) {
    const names = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final index = weekday.clamp(1, 7) - 1;
    return '${names[index]} evening';
  }

  /// The offer shows on the chosen evening, until this week is saved.
  static bool offer({required DateTime now, required String raw}) {
    if (now.hour < eveningHour || now.weekday != weekdayOf(raw)) return false;
    return !hasWeek(raw, weekKeyFor(now));
  }

  static String setWeekday(String raw, int weekday) {
    final book = _read(raw);
    return _write(raw, weekday.clamp(1, 7), book.entries);
  }

  static String save(String raw, WeekReflection entry) {
    if (!_weekKey.hasMatch(entry.weekKey)) return raw;
    final trimmed = _trim(entry);
    if (trimmed.good.isEmpty && trimmed.hard.isEmpty && trimmed.intention.isEmpty && trimmed.note.isEmpty) return raw;
    final book = _read(raw);
    final next = [
      trimmed,
      ...book.entries.where((row) => row.weekKey != entry.weekKey),
    ];
    if (next.length > maxKept) next.removeRange(maxKept, next.length);
    return _write(raw, book.day, next);
  }

  static String listTitle(WeekReflection entry, {required DateTime now, required bool gentle}) {
    final current = entry.weekKey == weekKeyFor(now);
    if (gentle) return current ? 'This week' : 'An earlier week';
    final parts = entry.weekKey.split('-');
    if (parts.length != 3) return 'A week';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final month = int.tryParse(parts[1]) ?? 1;
    final day = int.tryParse(parts[2]) ?? 1;
    final name = months[(month - 1).clamp(0, 11)];
    return 'Week of $day $name';
  }

  static WeekReflection _trim(WeekReflection entry) {
    String clip(String value, int max) {
      final clean = value.trim();
      return clean.length <= max ? clean : clean.substring(0, max);
    }

    return WeekReflection(
      weekKey: entry.weekKey,
      good: clip(entry.good, 40),
      hard: clip(entry.hard, 40),
      intention: clip(entry.intention, 40),
      note: clip(entry.note, noteLimit),
    );
  }

  static _Stored _read(String raw) {
    for (final row in raw.split(';')) {
      if (!row.startsWith('looks:')) continue;
      try {
        final decoded = jsonDecode(Uri.decodeComponent(row.substring('looks:'.length)));
        if (decoded is! Map) continue;
        final dayRaw = (decoded['d'] as num?)?.toInt() ?? DateTime.sunday;
        final day = dayRaw.clamp(1, 7);
        final entries = <WeekReflection>[];
        final list = decoded['e'];
        if (list is List) {
          for (final item in list) {
            if (item is! Map) continue;
            final week = item['w']?.toString() ?? '';
            if (!_weekKey.hasMatch(week)) continue;
            entries.add(WeekReflection(
              weekKey: week,
              good: item['g']?.toString() ?? '',
              hard: item['h']?.toString() ?? '',
              intention: item['i']?.toString() ?? '',
              note: item['n']?.toString() ?? '',
            ));
          }
        }
        return _Stored(day, entries);
      } catch (_) {
        return const _Stored(DateTime.sunday, []);
      }
    }
    return const _Stored(DateTime.sunday, []);
  }

  static String _write(String raw, int day, List<WeekReflection> entries) {
    final payload = jsonEncode({
      'd': day,
      'e': [
        for (final entry in entries)
          {'w': entry.weekKey, 'g': entry.good, 'h': entry.hard, 'i': entry.intention, 'n': entry.note},
      ],
    });
    final blob = 'looks:${Uri.encodeComponent(payload)}';
    final rest = raw.split(';').where((row) => row.isNotEmpty && !row.startsWith('looks:'));
    return [blob, ...rest].join(';');
  }
}

class _Stored {
  const _Stored(this.day, this.entries);

  final int day;
  final List<WeekReflection> entries;
}
