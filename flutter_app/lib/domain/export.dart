import 'dart:convert';

import '../data/db.dart';
import 'backup.dart';

class LocalExport {
  const LocalExport._();

  static String csv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  static String iso(int ms) => DateTime.fromMillisecondsSinceEpoch(ms).toIso8601String();

  static String mealsCsv(List<MealRow> meals) {
    final lines = ['time,name,kcal,protein_g,carbs_g,fat_g,in_window,source,pinned'];
    for (final meal in meals) {
      lines.add('${iso(meal.timestamp)},${csv(meal.name)},${meal.calories},${meal.proteinG},${meal.carbsG},${meal.fatG},${meal.withinWindow},${csv(meal.source)},${meal.pinned}');
    }
    return '${lines.join('\n')}\n';
  }

  static String fastsCsv(List<FastRow> fasts) {
    final lines = ['start,end,target_h,protocol,feel,note'];
    for (final fast in fasts) {
      lines.add('${iso(fast.startMs)},${fast.endMs == null ? '' : iso(fast.endMs!)},${fast.targetHours},${csv(fast.protocolId)},${csv(fast.feel ?? '')},${csv(fast.note)}');
    }
    return '${lines.join('\n')}\n';
  }

  static String weightsCsv(List<WeightRow> weights) {
    final lines = ['time,kg,source'];
    for (final row in weights) {
      lines.add('${iso(row.timestamp)},${row.kg},${csv(row.source)}');
    }
    return '${lines.join('\n')}\n';
  }

  static String checkInsCsv(List<({int atMs, String kind, int level, String word})> notes) {
    final lines = ['time,kind,level,word'];
    for (final note in notes) {
      lines.add('${iso(note.atMs)},${csv(note.kind)},${note.level},${csv(note.word)}');
    }
    return '${lines.join('\n')}\n';
  }

  static String archive({
    required List<MealRow> meals,
    required List<FastRow> fasts,
    required List<WaterRow> water,
    required List<WeightRow> weights,
    required List<({int atMs, String kind, int level, String word})> checkIns,
  }) {
    return '${mealsCsv(meals)}\n${fastsCsv(fasts)}\n${waterCsv(water)}\n${weightsCsv(weights)}\n${checkInsCsv(checkIns)}';
  }

  static String waterCsv(List<WaterRow> water) {
    final lines = ['time,ml'];
    for (final drop in water) {
      lines.add('${iso(drop.timestamp)},${drop.ml}');
    }
    return '${lines.join('\n')}\n';
  }

  static String bundle({
    required List<MealRow> meals,
    required List<FastRow> fasts,
    required List<WaterRow> water,
    required List<WeightRow> weights,
    required Map<String, Object?> prefs,
  }) {
    return jsonEncode({
      'app': 'SnapFast',
      'version': BackupDocument.formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'meals': [
        for (final meal in meals)
          {
            't': meal.timestamp,
            'name': meal.name,
            'kcal': meal.calories,
            'p': meal.proteinG,
            'c': meal.carbsG,
            'f': meal.fatG,
            'inWindow': meal.withinWindow,
            'src': meal.source,
            'items': meal.itemsJson,
            'pinned': meal.pinned,
          },
      ],
      'fasts': [
        for (final fast in fasts) {'start': fast.startMs, 'end': fast.endMs, 'target': fast.targetHours, 'protocol': fast.protocolId, 'feel': fast.feel, 'note': fast.note},
      ],
      'water': [
        for (final drop in water) {'t': drop.timestamp, 'ml': drop.ml},
      ],
      'weights': [
        for (final row in weights) {'t': row.timestamp, 'kg': row.kg, 'src': row.source},
      ],
      'prefs': prefs,
    });
  }
}

/// Weekly check-in stored as `week:energy:mood:helped` rows. No scores and no imagery.
class WeeklyNote {
  const WeeklyNote._();

  static String weekKey(DateTime now) {
    final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final m = monday.month.toString().padLeft(2, '0');
    final d = monday.day.toString().padLeft(2, '0');
    return '${monday.year}-$m-$d';
  }

  static String save(String existing, DateTime now, int energy, int mood, int helped) {
    final week = weekKey(now);
    final kept = existing.split(';').where((row) => row.isNotEmpty && !row.startsWith('$week:')).take(25);
    return [...kept, '$week:$energy:$mood:$helped'].join(';');
  }
}
