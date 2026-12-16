import 'dart:convert';

import 'day.dart';

class ChallengeKind {
  const ChallengeKind._();

  static const water = 'water';
  static const walk = 'walk';
  static const choices = {water, walk};
}

enum ChallengeMark { marked, pause, ahead }

/// A 7, 14, or 30 day stretch. A missed day stays a pause and does not reset the rest.
class GentleChallenge {
  const GentleChallenge({
    required this.kind,
    required this.days,
    required this.start,
    required this.marked,
    this.withCircle = false,
  });

  final String kind;
  final int days;
  final DateTime start;
  final Set<String> marked;
  final bool withCircle;

  static const lengths = [7, 14, 30];

  static GentleChallenge begin({
    required String kind,
    required int days,
    required DateTime start,
  }) {
    return GentleChallenge(
      kind: ChallengeKind.choices.contains(kind) ? kind : ChallengeKind.water,
      days: lengths.contains(days) ? days : 7,
      start: DateTime(start.year, start.month, start.day),
      marked: const {},
    );
  }

  DateTime get startDay => DateTime(start.year, start.month, start.day);

  bool inRange(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    return !date.isBefore(startDay) &&
        date.isBefore(DayKey.shift(startDay, days));
  }

  GentleChallenge mark(DateTime day) {
    if (!inRange(day)) return this;
    return GentleChallenge(
      kind: kind,
      days: days,
      start: startDay,
      marked: {...marked, key(day)},
      withCircle: withCircle,
    );
  }

  GentleChallenge copyWith({bool? withCircle}) {
    return GentleChallenge(
      kind: kind,
      days: days,
      start: startDay,
      marked: marked,
      withCircle: withCircle ?? this.withCircle,
    );
  }

  ChallengeMark markFor(DateTime day, DateTime today) {
    if (!inRange(day)) return ChallengeMark.ahead;
    if (marked.contains(key(day))) return ChallengeMark.marked;
    final date = DateTime(day.year, day.month, day.day);
    final now = DateTime(today.year, today.month, today.day);
    if (date.isBefore(now)) return ChallengeMark.pause;
    return ChallengeMark.ahead;
  }

  String tone({required bool gentle}) {
    if (gentle) return ChallengeCopy.gentleTone;
    final count = marked.where((item) {
      final date = _date(item);
      return date != null && inRange(date);
    }).length;
    return '$count days marked. A quiet day stays a pause.';
  }

  String encode() => jsonEncode({
    'kind': kind,
    'days': days,
    'start': key(startDay),
    'marked': marked.toList()..sort(),
    'withCircle': withCircle,
  });

  static GentleChallenge? decode(String raw) {
    if (raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    final kind = decoded['kind'];
    final days = decoded['days'];
    final start = decoded['start'];
    if (kind is! String || !ChallengeKind.choices.contains(kind)) return null;
    if (days is! int || !lengths.contains(days)) return null;
    if (start is! String) return null;
    final date = _date(start);
    if (date == null) return null;
    final marks = decoded['marked'];
    final marked = marks is List
        ? marks.whereType<String>().toSet()
        : <String>{};
    return GentleChallenge(
      kind: kind,
      days: days,
      start: date,
      marked: marked,
      withCircle: decoded['withCircle'] == true,
    );
  }

  static String key(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  static DateTime? _date(String raw) {
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }
}

class ChallengeCopy {
  const ChallengeCopy._();

  static const title = 'Challenges';
  static const hub = 'A gentle stretch that does not reset';
  static const lead = 'A week, two weeks, or a month. A quiet day is a pause.';
  static const water = 'Water at the opening';
  static const walk = 'A calm walk';
  static const begin = 'Begin';
  static const mark = 'Mark today';
  static const circle = 'With a circle';
  static const circleNote =
      'The circle only sees the fasting signal you already chose.';
  static const empty = 'A gentle stretch, if you want one.';
  static const gentleTone = 'Some days are marked. A quiet day stays a pause.';
  static const marked = 'Marked';
  static const pause = 'Pause';
  static const open = 'Open';

  static String kindLabel(String kind) =>
      kind == ChallengeKind.walk ? walk : water;

  static String lengthLabel(int days, {required bool gentle}) {
    if (!gentle) return '$days';
    return switch (days) {
      7 => 'A week',
      14 => 'Two weeks',
      _ => 'A month',
    };
  }
}
