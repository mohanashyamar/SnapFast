import 'cuisine.dart';
import 'food_lexicon.dart';
import 'food_match.dart';
import 'vision.dart';

/// A dish-book hit strong enough to skip the upload.
class LocalPlate {
  const LocalPlate._();

  static MealEstimate? fromHint(CuisineDb? db, String hint, {Map<String, String> fixes = const {}}) {
    final text = hint.trim();
    if (db == null || text.length < 2) return null;
    final remembered = FoodFixes.chosen(fixes, text);
    final dish = FoodMatch.best(db, remembered ?? text, minScore: 100);
    if (dish == null) return null;
    return MealEstimate(
      items: [MealItem(name: dish.english, grams: dish.grams, kcal: dish.kcal, p: dish.p, c: dish.c, f: dish.f)],
      confidence: 1,
      source: 'dish',
      fatAnswered: true,
      nameOverride: dish.english,
    );
  }
}

/// How the estimate should be described on the meal sheet.
class MealOrigin {
  const MealOrigin._();

  static const local = 'From your dishes';
  static const estimated = 'Estimated';

  static String? label(String source) {
    return switch (source) {
      'grok+db' || 'dish' || 'phone' || 'choice' || 'thali' || 'pin' || 'recent' => local,
      'grok' || 'text' => estimated,
      _ => null,
    };
  }
}
