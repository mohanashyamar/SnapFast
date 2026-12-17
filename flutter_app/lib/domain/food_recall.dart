import '../data/db.dart';
import 'vision.dart';

/// A food the person has logged, used for recent, frequent, and pinned rows.
class RecalledFood {
  const RecalledFood({
    required this.name,
    required this.grams,
    required this.kcal,
    required this.p,
    required this.c,
    required this.f,
    required this.lastMs,
    required this.count,
    required this.pinned,
  });

  final String name;
  final int grams;
  final int kcal;
  final double p;
  final double c;
  final double f;
  final int lastMs;
  final int count;
  final bool pinned;

  MealItem get item => MealItem(name: name, grams: grams <= 0 ? 100 : grams, kcal: kcal, p: p, c: c, f: f);
}

class FoodRecall {
  const FoodRecall._();

  static List<RecalledFood> recent(List<MealRow> meals, {int limit = 6}) => _rows(meals, limit: limit, frequent: false, pinnedOnly: false);

  static List<RecalledFood> frequent(List<MealRow> meals, {int limit = 6}) => _rows(meals, limit: limit, frequent: true, pinnedOnly: false);

  static List<RecalledFood> favourites(List<MealRow> meals, {int limit = 6}) => _rows(meals, limit: limit, frequent: false, pinnedOnly: true);

  static List<RecalledFood> _rows(List<MealRow> meals, {required int limit, required bool frequent, required bool pinnedOnly}) {
    final byName = <String, RecalledFood>{};
    final sorted = [...meals]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    for (final meal in sorted) {
      if (pinnedOnly && !meal.pinned) continue;
      for (final piece in _pieces(meal)) {
        final key = piece.name.trim().toLowerCase();
        if (key.isEmpty) continue;
        final prior = byName[key];
        if (prior == null) {
          byName[key] = RecalledFood(
            name: piece.name.trim(),
            grams: piece.grams,
            kcal: piece.kcal,
            p: piece.p,
            c: piece.c,
            f: piece.f,
            lastMs: meal.timestamp,
            count: 1,
            pinned: meal.pinned,
          );
        } else {
          byName[key] = RecalledFood(
            name: prior.name,
            grams: prior.grams,
            kcal: prior.kcal,
            p: prior.p,
            c: prior.c,
            f: prior.f,
            lastMs: prior.lastMs,
            count: prior.count + 1,
            pinned: prior.pinned || meal.pinned,
          );
        }
      }
    }
    final rows = byName.values.where((row) => !frequent || row.count >= 2).toList();
    rows.sort((a, b) {
      if (frequent) {
        final byCount = b.count.compareTo(a.count);
        if (byCount != 0) return byCount;
      }
      return b.lastMs.compareTo(a.lastMs);
    });
    return rows.take(limit).toList();
  }

  static List<({String name, int grams, int kcal, double p, double c, double f})> _pieces(MealRow meal) {
    final items = MealItems.decode(meal.itemsJson);
    if (items.isEmpty) {
      return [(name: meal.name, grams: 0, kcal: meal.calories, p: meal.proteinG, c: meal.carbsG, f: meal.fatG)];
    }
    return [for (final item in items) (name: item.name, grams: item.grams, kcal: item.kcal, p: item.p, c: item.c, f: item.f)];
  }
}
