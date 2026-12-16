import 'day.dart';

/// Saved fasting windows and an optional weekday plan for reminders.
class FastPreset {
  const FastPreset({required this.id, required this.label, required this.fastHours, required this.eatStartMinute});

  final String id;
  final String label;
  final int fastHours;
  final int eatStartMinute;

  static const builtIn = <FastPreset>[
    FastPreset(id: '12:12', label: '12:12', fastHours: 12, eatStartMinute: 8 * 60),
    FastPreset(id: '14:10', label: '14:10', fastHours: 14, eatStartMinute: 10 * 60),
    FastPreset(id: '16:8', label: '16:8', fastHours: 16, eatStartMinute: 12 * 60),
    FastPreset(id: '18:6', label: '18:6', fastHours: 18, eatStartMinute: 12 * 60),
    FastPreset(id: 'custom', label: 'Custom', fastHours: 0, eatStartMinute: -1),
  ];

  String get calmLabel => switch (id) {
        '12:12' => 'Balanced',
        '14:10' => 'Shorter',
        '16:8' => 'Steady',
        '18:6' => 'Longer',
        'custom' => 'Your plan',
        _ => 'Saved',
      };

  bool get isCustom => id == 'custom' || id.startsWith('s');
}

class PresetBook {
  const PresetBook._();

  static const maxSaved = 4;

  static List<FastPreset> saved(String raw) {
    final items = <FastPreset>[];
    for (final part in raw.split(';')) {
      if (part.isEmpty) continue;
      final bits = part.split('|');
      if (bits.length != 4) continue;
      final hours = int.tryParse(bits[2]);
      final start = int.tryParse(bits[3]);
      if (hours == null || start == null || hours <= 0) continue;
      final id = bits[0].replaceAll(RegExp(r'[^a-z0-9]'), '');
      if (id.isEmpty) continue;
      items.add(FastPreset(id: id, label: 'Saved', fastHours: hours.clamp(1, 23), eatStartMinute: start % 1440));
    }
    return items;
  }

  static String encode(List<FastPreset> items) {
    return [
      for (final item in items.take(maxSaved))
        if (item.id.startsWith('s')) '${item.id}|Saved|${item.fastHours}|${item.eatStartMinute}',
    ].join(';');
  }

  static List<FastPreset> all(String raw) => [...FastPreset.builtIn, ...saved(raw)];

  static FastPreset byId(String raw, String id, {required FastPreset fallback}) {
    for (final preset in all(raw)) {
      if (preset.id == id) return preset;
    }
    return fallback;
  }

  static FastPreset capture({required String raw, required int fastHours, required int eatStartMinute}) {
    var highest = 0;
    for (final item in saved(raw)) {
      if (!item.id.startsWith('s')) continue;
      final suffix = int.tryParse(item.id.substring(1)) ?? 0;
      if (suffix > highest) highest = suffix;
    }
    return FastPreset(id: 's${highest + 1}', label: 'Saved', fastHours: fastHours.clamp(1, 23), eatStartMinute: eatStartMinute % 1440);
  }

  static String addSaved(String raw, {required int fastHours, required int eatStartMinute}) {
    final items = [...saved(raw), capture(raw: raw, fastHours: fastHours, eatStartMinute: eatStartMinute)];
    final trimmed = items.length > maxSaved ? items.sublist(items.length - maxSaved) : items;
    return encode(trimmed);
  }

  static String readDay(String plan, int weekday) {
    for (final part in plan.split(';')) {
      final cut = part.indexOf('=');
      if (cut <= 0) continue;
      if (int.tryParse(part.substring(0, cut)) == weekday) return part.substring(cut + 1);
    }
    return '';
  }

  static String writeDay(String plan, int weekday, String id) {
    final kept = [
      for (final part in plan.split(';'))
        if (part.isNotEmpty && !part.startsWith('$weekday=')) part,
    ];
    kept.add('$weekday=$id');
    kept.sort();
    return kept.join(';');
  }

  static String cycleDay(String plan, String raw, int weekday) {
    final presets = all(raw);
    final current = readDay(plan, weekday);
    final index = presets.indexWhere((preset) => preset.id == current);
    final next = presets[(index + 1) % presets.length];
    return writeDay(plan, weekday, next.id);
  }

  static FastPreset forWeekday(String plan, String raw, int weekday, {required FastPreset fallback}) {
    final id = readDay(plan, weekday);
    if (id.isEmpty) return fallback;
    return byId(raw, id, fallback: fallback);
  }
}

/// The window a reminder should use. A weekly plan speaks 15 minutes early.
class ReminderWindow {
  const ReminderWindow._();

  static const leadMinutes = 15;

  static ({int eatStart, int fastHours, int lead}) resolve({
    required bool weekPlanOn,
    required String weekPlan,
    required String savedPresets,
    required int eatingStartMinute,
    required int fastHours,
    required DateTime now,
  }) {
    if (!weekPlanOn) {
      return (eatStart: eatingStartMinute, fastHours: fastHours, lead: 0);
    }
    final fallback = FastPreset(id: 'now', label: 'Now', fastHours: fastHours, eatStartMinute: eatingStartMinute);
    final today = PresetBook.forWeekday(weekPlan, savedPresets, now.weekday, fallback: fallback);
    final eat = today.eatStartMinute >= 0 ? today.eatStartMinute : eatingStartMinute;
    final open = DateTime(now.year, now.month, now.day, (eat ~/ 60) % 24, eat % 60);
    final tomorrow = DayKey.shift(now, 1);
    final preset = open.isAfter(now) ? today : PresetBook.forWeekday(weekPlan, savedPresets, tomorrow.weekday, fallback: fallback);
    final hours = preset.fastHours > 0 ? preset.fastHours : fastHours;
    final start = preset.eatStartMinute >= 0 ? preset.eatStartMinute : eatingStartMinute;
    return (eatStart: start, fastHours: hours.clamp(0, 23), lead: leadMinutes);
  }
}
