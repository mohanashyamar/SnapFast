import 'day.dart';

/// Zero and Fasty fast-history CSV, with a preview and a dedupe step.
class ImportedFast {
  const ImportedFast({required this.start, required this.end, required this.kind});

  final DateTime start;
  final DateTime end;
  final String kind;

  int get hours => end.difference(start).inMinutes.abs() ~/ 60;
}

class FastImport {
  const FastImport._();

  static const alreadyHere = 'These fasts are already here.';
  static const noneFound = 'No fasts were found in that file.';
  static const gentleAdded = 'Some fasts can be added. Ones already here stay as they are.';

  static List<ImportedFast> parse(String csv) {
    final lines = csv.split(RegExp(r'\r?\n')).where((line) => line.trim().isNotEmpty).toList();
    if (lines.length < 2) return const [];
    final header = _cells(lines.first).map((cell) => cell.toLowerCase().trim()).toList();
    final kind = _kind(header);
    final startAt = _index(header, const ['start', 'start time', 'start_time', 'started', 'fast start', 'begin']);
    final endAt = _index(header, const ['end', 'end time', 'end_time', 'ended', 'stopped', 'stop', 'fast end']);
    final dateAt = _index(header, const ['date', 'day']);
    if (startAt < 0 || endAt < 0) return const [];
    final rows = <ImportedFast>[];
    for (final line in lines.skip(1)) {
      final cells = _cells(line);
      if (startAt >= cells.length || endAt >= cells.length) continue;
      final date = dateAt >= 0 && dateAt < cells.length ? cells[dateAt] : '';
      final start = _when(cells[startAt], date);
      final end = _when(cells[endAt], date);
      if (start == null || end == null) continue;
      final finish = end.isAfter(start) ? end : DayKey.shift(end, 1);
      if (!finish.isAfter(start)) continue;
      rows.add(ImportedFast(start: start, end: finish, kind: kind));
    }
    return rows;
  }

  /// Drops a row whose start is within a minute of a fast already stored.
  static List<ImportedFast> fresh(List<ImportedFast> rows, List<int> existingStartMs) {
    return [
      for (final row in rows)
        if (!existingStartMs.any((ms) => (ms - row.start.millisecondsSinceEpoch).abs() < 60000)) row,
    ];
  }

  static String preview({required int added, required int skipped, required bool gentle}) {
    if (added <= 0 && skipped <= 0) return noneFound;
    if (gentle) return added <= 0 ? alreadyHere : gentleAdded;
    if (added <= 0) return alreadyHere;
    final extra = skipped > 0 ? ' $skipped already here stay as they are.' : '';
    return '$added fasts can be added.$extra';
  }

  static String _kind(List<String> header) {
    final joined = header.join(' ');
    if (joined.contains('fasty') || joined.contains('stopped') || header.contains('date')) return 'fasty';
    return 'zero';
  }

  static int _index(List<String> header, List<String> names) {
    for (var i = 0; i < header.length; i++) {
      if (names.contains(header[i])) return i;
    }
    return -1;
  }

  static List<String> _cells(String line) {
    final out = <String>[];
    final buf = StringBuffer();
    var quoted = false;
    for (final rune in line.runes) {
      final char = String.fromCharCode(rune);
      if (char == '"') {
        quoted = !quoted;
      } else if (char == ',' && !quoted) {
        out.add(buf.toString().trim());
        buf.clear();
      } else {
        buf.write(char);
      }
    }
    out.add(buf.toString().trim());
    return out;
  }

  static DateTime? _when(String raw, String date) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    final direct = DateTime.tryParse(text.replaceFirst(' ', 'T'));
    if (direct != null) return direct;
    final clock = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(text);
    if (clock == null) return null;
    final day = _day(date);
    if (day == null) return null;
    return DateTime(day.year, day.month, day.day, int.parse(clock.group(1)!), int.parse(clock.group(2)!));
  }

  static DateTime? _day(String raw) {
    final iso = DateTime.tryParse(raw.trim());
    if (iso != null) return iso;
    final slash = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(raw.trim());
    if (slash == null) return null;
    return DateTime(int.parse(slash.group(3)!), int.parse(slash.group(1)!), int.parse(slash.group(2)!));
  }
}
