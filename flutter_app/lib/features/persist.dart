import 'package:drift/drift.dart' show Value;

import '../data/db.dart';
import '../domain/vision.dart';

MealRowsCompanion quickLogCompanion(MealRow meal, {required int timestamp, bool withinWindow = true}) {
  return MealRowsCompanion.insert(
    timestamp: timestamp,
    name: meal.name,
    calories: meal.calories,
    proteinG: meal.proteinG,
    carbsG: meal.carbsG,
    fatG: meal.fatG,
    withinWindow: Value(withinWindow),
    source: const Value('pin'),
    itemsJson: Value(meal.itemsJson),
    pinned: const Value(false),
  );
}

MealRowsCompanion mealCompanion(MealEstimate estimate, {required int timestamp, required bool withinWindow, String source = 'snap'}) {
  final items = estimate.forLog();
  return MealRowsCompanion.insert(
    timestamp: timestamp,
    name: estimate.name,
    calories: estimate.calories,
    proteinG: estimate.proteinG,
    carbsG: estimate.carbsG,
    fatG: estimate.fatG,
    withinWindow: Value(withinWindow),
    source: Value(source),
    itemsJson: Value(MealItems.encode(items)),
  );
}

MealEstimate estimateFromMeal(MealRow row) {
  final items = MealItems.decode(row.itemsJson);
  return MealEstimate(
    items: items.isEmpty
        ? [MealItem(name: row.name, grams: 0, kcal: row.calories, p: row.proteinG, c: row.carbsG, f: row.fatG)]
        : items,
    confidence: 1,
    source: row.source,
    nameOverride: row.name,
    fatAnswered: true,
    addedFatG: 0,
  );
}
