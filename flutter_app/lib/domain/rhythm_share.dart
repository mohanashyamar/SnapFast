import '../data/db.dart';
import 'day.dart';
import 'fast_log.dart';
import 'fasting.dart';
import 'rhythm.dart';

/// Publication copy for the weekly rhythm card. Faith and Gentle stay free of digits.
class RhythmShare {
  const RhythmShare._();

  static List<T> tail<T>(List<T> rows, [int count = 7]) => rows.length <= count ? rows : rows.sublist(rows.length - count);

  static List<String> feelsFor(List<FastRow> fasts, List<DateTime> days) {
    final shown = tail(days);
    if (shown.isEmpty) return const [];
    final keys = shown.map(DayKey.of).toSet();
    final out = <String>[];
    for (final fast in fasts) {
      if (!keys.contains(DayKey.fromMs(fast.startMs))) continue;
      final feel = fast.feel;
      if (feel != null && feel.isNotEmpty) out.add(feel);
    }
    return out;
  }

  static String feelLine({required List<String> feels, required bool gentle, required bool faith}) {
    final labels = <String>[];
    for (final raw in feels) {
      final feel = FastLog.parseFeel(raw);
      if (feel == null) continue;
      final label = FastTone.feelLabel(feel, faith: faith);
      if (!labels.contains(label)) labels.add(label);
    }
    if (labels.isEmpty) {
      if (faith) return 'A quiet week, kept in its own time.';
      if (gentle) return 'The week can stay this quiet.';
      return 'Feel notes show here once a fast has one.';
    }
    final joined = labels.length == 1 ? labels.single : '${labels.sublist(0, labels.length - 1).join(', ')} and ${labels.last}';
    if (faith || gentle) return '$joined sat with this week.';
    return 'Feel notes: $joined.';
  }

  static RhythmShareCopy card({
    required List<DayMark> marks,
    required List<DateTime> days,
    required List<String> feels,
    required bool gentle,
    required bool faith,
  }) {
    final recentMarks = tail(marks);
    final recentDays = tail(days);
    final recap = RhythmRules.week(marks: recentMarks, days: recentDays, gentle: gentle, faith: faith);
    final feel = feelLine(feels: feels, gentle: gentle, faith: faith);
    if (faith) {
      final any = recentMarks.any((mark) => mark == DayMark.good);
      return RhythmShareCopy(
        title: 'This week',
        well: any ? 'Filled stones kept a rhythm.' : 'A quiet week.',
        pattern: 'A bar is a rest day. An open circle is a missed day.',
        idea: '',
        feel: feel,
      );
    }
    return RhythmShareCopy(
      title: 'Weekly rhythm',
      well: recap.well,
      pattern: recap.pattern,
      idea: recap.idea,
      feel: feel,
    );
  }
}

class RhythmShareCopy {
  const RhythmShareCopy({required this.title, required this.well, required this.pattern, required this.idea, required this.feel});

  final String title;
  final String well;
  final String pattern;
  final String idea;
  final String feel;
}
