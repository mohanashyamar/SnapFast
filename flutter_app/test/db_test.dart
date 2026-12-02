import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'package:snapfast/data/db.dart';
import 'package:snapfast/domain/vision.dart';
import 'package:snapfast/features/persist.dart';

void main() {
  test('meals keep the per-item breakdown and stay editable', () async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    final estimate = MealEstimate(
      items: const [
        MealItem(name: 'Rice', grams: 150, kcal: 195, p: 4, c: 42, f: 0.5),
        MealItem(name: 'Dal', grams: 120, kcal: 140, p: 8, c: 20, f: 3),
      ],
      confidence: 0.8,
      source: 'grok',
      addedFatG: 0,
    );
    final id = await db.insertMeal(mealCompanion(estimate, timestamp: 1000, withinWindow: true));
    final stored = await db.allMeals();
    expect(stored, hasLength(1));
    expect(stored.single.id, id);
    expect(MealItems.decode(stored.single.itemsJson), hasLength(2));

    final edited = estimate.withGrams(0, 200);
    final items = edited.forLog();
    await db.replaceMeal(stored.single.copyWith(
      calories: edited.calories,
      proteinG: edited.proteinG,
      carbsG: edited.carbsG,
      fatG: edited.fatG,
      itemsJson: MealItems.encode(items),
    ));
    final again = await db.allMeals();
    expect(again.single.calories, edited.calories);
    expect(MealItems.decode(again.single.itemsJson).first.grams, 200);

    await db.insertFast(FastRowsCompanion.insert(startMs: 1, endMs: const Value(2), targetHours: 16, protocolId: '16:8'));
    await db.insertWater(3, 250);
    expect(await db.allFasts(), hasLength(1));
    expect((await db.allWater()).single.ml, 250);
  });
}
