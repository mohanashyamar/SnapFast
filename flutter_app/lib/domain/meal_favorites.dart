import '../data/db.dart';

/// Pinned meals, one row per name, newest first.
class MealFavorites {
  const MealFavorites._();

  static List<MealRow> pinned(List<MealRow> meals, {int limit = 8}) {
    final sorted = [...meals]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final seen = <String>{};
    final out = <MealRow>[];
    for (final meal in sorted) {
      if (!meal.pinned) continue;
      final key = meal.name.trim().toLowerCase();
      if (key.isEmpty || !seen.add(key)) continue;
      out.add(meal);
      if (out.length >= limit) break;
    }
    return out;
  }
}
