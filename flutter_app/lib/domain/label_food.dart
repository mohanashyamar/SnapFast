import 'dart:convert';

import 'vision.dart';

/// A nutrition label read into one custom food. Missing numbers stay blank.
class LabelFood {
  const LabelFood({required this.name, required this.grams, required this.kcal, required this.p, required this.c, required this.f});

  final String name;
  final int grams;
  final int kcal;
  final double p;
  final double c;
  final double f;

  static const offlineNote = 'The label stayed on this phone. Type the numbers if you want.';
  static const readyNote = 'Check the label numbers, then save the food if they look right.';

  static LabelFood? parse(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final name = (decoded['name'] as String?)?.trim() ?? '';
      if (name.isEmpty) return null;
      final kcal = _num(decoded, 'calories') ?? _num(decoded, 'kcal');
      if (kcal == null) return null;
      return LabelFood(
        name: name,
        grams: (_num(decoded, 'grams') ?? _num(decoded, 'serving_g') ?? 100).round().clamp(1, 4000),
        kcal: kcal.round().clamp(0, 5000),
        p: (_num(decoded, 'protein_g') ?? 0).clamp(0, 500),
        c: (_num(decoded, 'carbs_g') ?? 0).clamp(0, 500),
        f: (_num(decoded, 'fat_g') ?? 0).clamp(0, 500),
      );
    } catch (_) {
      return null;
    }
  }

  MealItem toItem() => MealItem(name: name, grams: grams, kcal: kcal, p: p, c: c, f: f);

  static double? _num(Map<dynamic, dynamic> json, String key) {
    final value = json[key];
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
