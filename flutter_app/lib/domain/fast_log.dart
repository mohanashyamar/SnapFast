import 'fasting.dart';

/// A kept fast as a closed window. An open fast uses [endMs] of "now".
class FastWindow {
  const FastWindow({this.id, required this.startMs, required this.endMs});

  final int? id;
  final int startMs;
  final int endMs;
}

enum FastFeel { quiet, steady, bright }

enum FastEditIssue { endBeforeStart, inFuture, tooShort, tooLong, gentleCap, overlaps }

class FastEdit {
  const FastEdit({
    required this.start,
    required this.end,
    required this.targetHours,
    required this.feel,
    required this.note,
  });

  final DateTime start;
  final DateTime end;
  final int targetHours;
  final FastFeel? feel;
  final String note;
}

class FastEditResult {
  const FastEditResult._({this.edit, this.issue});

  const FastEditResult.ok(FastEdit edit) : this._(edit: edit);

  const FastEditResult.bad(FastEditIssue issue) : this._(issue: issue);

  final FastEdit? edit;
  final FastEditIssue? issue;

  bool get ok => edit != null;
}

/// Validates a backfilled or adjusted fast and keeps the check-in calm.
class FastLog {
  const FastLog._();

  static const minMinutes = 30;
  static const maxHours = 48;
  static const maxNote = 160;
  static const clockGrace = Duration(seconds: 60);

  static FastFeel? parseFeel(String? raw) => switch (raw) {
        'quiet' => FastFeel.quiet,
        'steady' => FastFeel.steady,
        'bright' => FastFeel.bright,
        _ => null,
      };

  static String cleanNote(String raw) {
    final trimmed = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (trimmed.length <= maxNote) return trimmed;
    return trimmed.substring(0, maxNote).trimRight();
  }

  /// A window that ends at [now] and is long enough to keep.
  static ({DateTime start, DateTime end}) suggest(DateTime day, DateTime now) {
    var start = DateTime(day.year, day.month, day.day, 20);
    var end = start.add(const Duration(hours: 12));
    if (!end.isAfter(now)) return (start: start, end: end);
    end = now;
    if (end.difference(start).inMinutes < minMinutes) {
      start = now.subtract(const Duration(hours: 12));
      end = now;
    }
    if (!start.isBefore(end)) start = end.subtract(const Duration(hours: 12));
    return (start: start, end: end);
  }

  static int plannedTarget({required int plannedHours, required bool gentleSupport}) {
    final cap = gentleSupport ? FastingEngine.gentleCapHours : maxHours;
    final planned = plannedHours <= 0 ? cap : plannedHours;
    return planned.clamp(1, cap);
  }

  static FastEditResult validate({
    required DateTime start,
    required DateTime end,
    required DateTime now,
    required bool gentleSupport,
    required int plannedHours,
    required List<FastWindow> others,
    FastFeel? feel,
    String note = '',
  }) {
    final latest = now.add(clockGrace);
    if (!end.isAfter(start)) return const FastEditResult.bad(FastEditIssue.endBeforeStart);
    if (start.isAfter(latest) || end.isAfter(latest)) return const FastEditResult.bad(FastEditIssue.inFuture);
    final minutes = end.difference(start).inMinutes;
    if (minutes < minMinutes) return const FastEditResult.bad(FastEditIssue.tooShort);
    if (gentleSupport && minutes > FastingEngine.gentleCapHours * 60) {
      return const FastEditResult.bad(FastEditIssue.gentleCap);
    }
    if (minutes > maxHours * 60) return const FastEditResult.bad(FastEditIssue.tooLong);
    final startMs = start.millisecondsSinceEpoch;
    final endMs = end.millisecondsSinceEpoch;
    for (final other in others) {
      if (startMs < other.endMs && other.startMs < endMs) {
        return const FastEditResult.bad(FastEditIssue.overlaps);
      }
    }
    return FastEditResult.ok(FastEdit(
      start: start,
      end: end,
      targetHours: plannedTarget(plannedHours: plannedHours, gentleSupport: gentleSupport),
      feel: feel,
      note: cleanNote(note),
    ));
  }

  static List<FastWindow> windows(
    Iterable<({int id, int startMs, int? endMs})> fasts, {
    required int nowMs,
    int? exceptId,
    int? activeStartMs,
  }) {
    final out = <FastWindow>[
      for (final fast in fasts)
        if (fast.id != exceptId) FastWindow(id: fast.id, startMs: fast.startMs, endMs: fast.endMs ?? nowMs),
    ];
    if (activeStartMs != null && activeStartMs > 0) {
      out.add(FastWindow(startMs: activeStartMs, endMs: nowMs < activeStartMs ? activeStartMs : nowMs));
    }
    return out;
  }
}

/// App-authored fast copy. Gentle and Faith stay free of digits and scores.
class FastTone {
  const FastTone._();

  static final _digit = RegExp(r'\d');

  static bool calm(String text) => !_digit.hasMatch(text);

  static String prompt({required bool gentle, required bool faith}) {
    if (faith) return 'How this time felt, if you want to remember. Optional.';
    if (gentle) return 'A quiet note on how you felt. Optional.';
    return 'Feel and energy, if you want a note.';
  }

  static String noteLabel({required bool gentle, required bool faith}) {
    if (faith) return 'A private note';
    if (gentle) return 'A note, if you want';
    return 'Note';
  }

  static String feelLabel(FastFeel feel, {required bool faith}) => switch (feel) {
        FastFeel.quiet => faith ? 'Still' : 'Quiet',
        FastFeel.steady => 'Steady',
        FastFeel.bright => faith ? 'At ease' : 'Bright',
      };

  static String summary({
    required bool gentle,
    required bool faith,
    required int startMs,
    required int? endMs,
    required String protocolId,
    required int targetHours,
    String? feel,
  }) {
    final parsed = FastLog.parseFeel(feel);
    if (gentle || faith) {
      if (parsed == null) return faith ? 'A fast is kept.' : 'Fast logged';
      final word = feelLabel(parsed, faith: faith);
      return faith ? 'A fast is kept. $word.' : 'Fast logged. $word.';
    }
    final length = endMs == null ? '$targetHours h' : lengthLabel(startMs, endMs);
    final extra = parsed == null ? '' : '  ·  ${feelLabel(parsed, faith: false)}';
    return '$protocolId  ·  $length$extra';
  }

  static String lengthLabel(int startMs, int endMs) {
    final minutes = DateTime.fromMillisecondsSinceEpoch(endMs).difference(DateTime.fromMillisecondsSinceEpoch(startMs)).inMinutes;
    final safe = minutes < 0 ? 0 : minutes;
    final hours = safe ~/ 60;
    final mins = safe % 60;
    if (hours == 0) return '$mins m';
    if (mins == 0) return '$hours h';
    return '$hours h $mins m';
  }

  static String issue(FastEditIssue problem, {required bool gentle, required bool faith}) {
    final quiet = gentle || faith;
    return switch (problem) {
      FastEditIssue.endBeforeStart => 'The end needs to come after the start.',
      FastEditIssue.inFuture => 'That time has not arrived yet.',
      FastEditIssue.tooShort => quiet ? 'That stretch is too brief to keep.' : 'A kept fast needs at least 30 minutes.',
      FastEditIssue.tooLong => quiet ? 'This stretch is longer than a single fast here.' : 'A single fast stays within 48 hours.',
      FastEditIssue.gentleCap => quiet ? 'This stretch is longer than the shorter day you chose.' : 'Gentle support keeps this fast within 14 hours.',
      FastEditIssue.overlaps => 'This overlaps another fast.',
    };
  }
}
