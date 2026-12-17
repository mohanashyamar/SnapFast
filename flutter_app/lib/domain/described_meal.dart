import 'cuisine.dart';
import 'food_match.dart';
import 'vision.dart';

/// A typed or spoken meal description, turned into editable items.
class DescribedMeal {
  const DescribedMeal._();

  static const offlineNote = 'The description stayed on this phone. Adjust the items if you want.';
  static const emptyNote = 'A short description is enough, when you want one.';

  static List<String> phrases(String text) {
    final parts = text.split(RegExp(r'\b(?:and|with|plus)\b|,|;', caseSensitive: false));
    return [
      for (final part in parts)
        if (part.trim().length >= 3) part.trim(),
    ].take(MealItems.max).toList();
  }

  /// Catalog matches when the proxy cannot answer. Unknown foods stay editable.
  static MealEstimate local(String text, CuisineDb? dishes, {String? cuisine}) {
    final clean = text.trim();
    final items = <MealItem>[];
    for (final phrase in phrases(clean)) {
      final dish = FoodMatch.best(dishes, phrase, cuisine: cuisine, minScore: 80);
      if (dish == null) continue;
      items.add(MealItem(name: dish.english, grams: dish.grams, kcal: dish.kcal, p: dish.p, c: dish.c, f: dish.f));
    }
    if (items.isEmpty) {
      final name = clean.isEmpty ? 'Meal' : clean;
      return MealEstimate(
        items: [MealItem(name: name, grams: 0, kcal: 0, p: 0, c: 0, f: 0, macrosKnown: false)],
        confidence: 0.2,
        source: 'phone',
        needsUserReview: true,
        nameOverride: name,
      );
    }
    return MealEstimate(
      items: items,
      confidence: 0.55,
      source: 'phone',
      needsUserReview: true,
      nameOverride: clean,
    );
  }

  /// Prefer the proxy estimate. A miss falls back to the phone copy.
  static MealEstimate choose({
    required String text,
    required MealEstimate remote,
    required CuisineDb? dishes,
    String? cuisine,
  }) {
    if (text.trim().isEmpty) return MealEstimate.problem('failed', 'text');
    if (remote.errorCode == null && remote.isFood && remote.items.isNotEmpty) return remote;
    return local(text, dishes, cuisine: cuisine);
  }
}
