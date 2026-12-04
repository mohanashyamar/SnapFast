import 'dart:convert';

class Lesson {
  const Lesson({required this.id, required this.title, required this.body, required this.gentle, required this.faith});

  final String id;
  final String title;
  final String body;
  final String gentle;
  final String faith;

  static Lesson fromJson(Map<String, dynamic> json) {
    return Lesson(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      gentle: json['gentle'] as String? ?? '',
      faith: json['faith'] as String? ?? '',
    );
  }
}

class LessonBook {
  const LessonBook._();

  static const disclaimer = 'This is not medical advice.';

  static List<Lesson> parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return [
      for (final row in decoded)
        if (row is Map) Lesson.fromJson(Map<String, dynamic>.from(row)),
    ];
  }

  /// One lesson a day, including today. Earlier lessons stay open. No penalty for a gap.
  static int unlocked({required DateTime? start, required DateTime now, required int total}) {
    if (total <= 0) return 0;
    if (start == null) return 1;
    final days = DateTime(now.year, now.month, now.day).difference(DateTime(start.year, start.month, start.day)).inDays;
    if (days < 0) return 1;
    final count = days + 1;
    if (count > total) return total;
    return count;
  }

  static String text(Lesson lesson, {required bool gentle, required bool faith}) {
    if (gentle) return lesson.gentle;
    if (faith) return lesson.faith;
    return lesson.body;
  }
}
