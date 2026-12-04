import 'package:drift/drift.dart' show Value;

import '../data/db.dart';
import '../domain/meal_timing.dart';
import '../domain/vision.dart';

MealRowsCompanion quickLogCompanion(MealRow meal, {required int timestamp, bool withinWindow = true}) {
  return MealRowsCompanion.insert(
    timestamp: timestamp,
    name: meal.name,
    calories: meal.calories,
    proteinG: meal.proteinG,
    carbsG: meal.carbsG,
    fatG: meal.fatG,
    fiberG: Value(meal.fiberG),
    sugarG: Value(meal.sugarG),
    sodiumMg: Value(meal.sodiumMg),
    withinWindow: Value(withinWindow),
    source: const Value('pin'),
    itemsJson: Value(meal.itemsJson),
    pinned: const Value(false),
  );
}

/// Copies items, macros, and an optional note onto today. The photo and pin stay with the original.
MealRowsCompanion duplicateForToday(MealRow meal, {required DateTime now, required bool withinWindow}) {
  final when = MealTiming.forToday(DateTime.fromMillisecondsSinceEpoch(meal.timestamp), now);
  return MealRowsCompanion.insert(
    timestamp: when.millisecondsSinceEpoch,
    name: meal.name,
    calories: meal.calories,
    proteinG: meal.proteinG,
    carbsG: meal.carbsG,
    fatG: meal.fatG,
    fiberG: Value(meal.fiberG),
    sugarG: Value(meal.sugarG),
    sodiumMg: Value(meal.sodiumMg),
    withinWindow: Value(withinWindow),
    source: const Value('today'),
    itemsJson: Value(MealItems.carry(meal.itemsJson)),
    pinned: const Value(false),
  );
}

MealRowsCompanion mealCompanion(MealEstimate estimate, {required int timestamp, required bool withinWindow, String source = 'snap', String note = ''}) {
  final items = estimate.forLog();
  return MealRowsCompanion.insert(
    timestamp: timestamp,
    name: estimate.name,
    calories: estimate.calories,
    proteinG: estimate.proteinG,
    carbsG: estimate.carbsG,
    fatG: estimate.fatG,
    fiberG: Value(estimate.fiberG),
    sugarG: Value(estimate.sugarG),
    sodiumMg: Value(estimate.sodiumMg),
    withinWindow: Value(withinWindow),
    source: Value(source),
    itemsJson: Value(MealItems.encode(items, note: note)),
  );
}

MealEstimate estimateFromMeal(MealRow row) {
  final items = MealItems.decode(row.itemsJson);
  return MealEstimate(
    items: items.isEmpty
        ? [MealItem(name: row.name, grams: 0, kcal: row.calories, p: row.proteinG, c: row.carbsG, f: row.fatG, fiber: row.fiberG, sugar: row.sugarG, sodium: row.sodiumMg)]
        : items,
    confidence: 1,
    source: row.source,
    nameOverride: row.name,
    fatAnswered: true,
    addedFatG: 0,
  );
}
