import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;

import '../data/db.dart';
import '../data/meal_photos.dart';
import '../debug_log.dart';
import '../domain/meal_timing.dart';
import '../domain/vision.dart';
import '../state/providers.dart';
import '../widgets/meal_editor.dart';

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

MealRowsCompanion mealCompanion(
  MealEstimate estimate, {
  required int timestamp,
  required bool withinWindow,
  String source = 'snap',
  String note = '',
  String? photoPath,
}) {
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
    photoPath: photoPath == null || photoPath.isEmpty ? const Value.absent() : Value(photoPath),
  );
}

/// Writes the downsampled photo, then the meal. A free scan is spent only after that insert.
Future<void> logMeal({
  required SnapFastDb db,
  required SettingsController settings,
  required MealEdit edit,
  required bool withinWindow,
  Uint8List? photo,
  bool spendScan = false,
}) async {
  String? photoPath;
  if (photo != null) {
    try {
      photoPath = await MealPhotos.save(photo);
    } catch (error) {
      debugNote('meal photo', error);
    }
  }
  try {
    await db.insertMeal(mealCompanion(
      edit.estimate,
      timestamp: edit.loggedAt.millisecondsSinceEpoch,
      withinWindow: withinWindow,
      note: edit.note,
      photoPath: photoPath,
    ));
  } catch (error) {
    await MealPhotos.deleteIfOwned(photoPath);
    rethrow;
  }
  if (spendScan) await settings.noteScan(edit.estimate, edit.loggedAt);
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
