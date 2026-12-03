import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'db.g.dart';

class MealRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get timestamp => integer()();
  TextColumn get name => text()();
  IntColumn get calories => integer()();
  RealColumn get proteinG => real()();
  RealColumn get carbsG => real()();
  RealColumn get fatG => real()();
  TextColumn get photoPath => text().nullable()();
  BoolColumn get withinWindow => boolean().withDefault(const Constant(true))();
  TextColumn get source => text().withDefault(const Constant('manual'))();
  TextColumn get itemsJson => text().withDefault(const Constant(''))();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
}

class FastRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get startMs => integer()();
  IntColumn get endMs => integer().nullable()();
  IntColumn get targetHours => integer()();
  TextColumn get protocolId => text()();
  TextColumn get feel => text().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
}

class WaterRows extends Table {
  @override
  String get tableName => 'water';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get timestamp => integer()();
  IntColumn get ml => integer()();
}

class WeightRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get timestamp => integer()();
  RealColumn get kg => real()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
}

class StageDiscoveries extends Table {
  TextColumn get stage => text()();
  IntColumn get unlockedAt => integer()();

  @override
  Set<Column> get primaryKey => {stage};
}

class Milestones extends Table {
  TextColumn get id => text()();
  IntColumn get unlockedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class Cosmetics extends Table {
  TextColumn get id => text()();
  IntColumn get unlockedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class CustomFoodRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get grams => integer()();
  IntColumn get kcal => integer()();
  RealColumn get proteinG => real()();
  RealColumn get carbsG => real()();
  RealColumn get fatG => real()();
}

@DriftDatabase(tables: [MealRows, FastRows, WaterRows, WeightRows, CustomFoodRows, StageDiscoveries, Milestones, Cosmetics])
class SnapFastDb extends _$SnapFastDb {
  SnapFastDb(super.e);

  SnapFastDb.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (migrator) async {
          await migrator.createAll();
          await _indexes();
        },
        onUpgrade: (migrator, from, to) async {
          if (from < 2) await _indexes();
          if (from < 3) await _rhythmTables(migrator);
          if (from < 4) await _phase6Columns(migrator);
        },
      );

  Future<void> _rhythmTables(Migrator migrator) async {
    await migrator.createTable(stageDiscoveries);
    await migrator.createTable(milestones);
    await migrator.createTable(cosmetics);
  }

  Future<void> _phase6Columns(Migrator migrator) async {
    await migrator.addColumn(mealRows, mealRows.pinned);
    await migrator.addColumn(fastRows, fastRows.feel);
    await migrator.addColumn(fastRows, fastRows.note);
  }

  Future<void> _indexes() async {
    await customStatement('CREATE INDEX IF NOT EXISTS idx_meal_timestamp ON meal_rows (timestamp)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_fast_start ON fast_rows (start_ms)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_water_timestamp ON water (timestamp)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_weight_timestamp ON weight_rows (timestamp)');
  }

  static Future<SnapFastDb> open() async {
    return SnapFastDb(LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      return NativeDatabase(File(p.join(dir.path, 'snapfast.db')));
    }));
  }

  Future<List<MealRow>> allMeals() => (select(mealRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).get();

  Stream<List<MealRow>> watchMeals() => (select(mealRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).watch();

  Future<int> insertMeal(MealRowsCompanion row) => into(mealRows).insert(row);

  Future<bool> replaceMeal(MealRow row) => update(mealRows).replace(row);

  Future<int> deleteMeal(int id) => (delete(mealRows)..where((t) => t.id.equals(id))).go();

  Future<bool> replaceFast(FastRow row) => update(fastRows).replace(row);

  Future<List<FastRow>> allFasts() => (select(fastRows)..orderBy([(t) => OrderingTerm.desc(t.startMs)])).get();

  Stream<List<FastRow>> watchFasts() => (select(fastRows)..orderBy([(t) => OrderingTerm.desc(t.startMs)])).watch();

  Future<int> insertFast(FastRowsCompanion row) => into(fastRows).insert(row);

  Future<int> deleteFast(int id) => (delete(fastRows)..where((t) => t.id.equals(id))).go();

  Future<int> deleteWater(int id) => (delete(waterRows)..where((t) => t.id.equals(id))).go();

  Future<int> deleteWeight(int id) => (delete(weightRows)..where((t) => t.id.equals(id))).go();

  Stream<List<WeightRow>> watchWeights() => (select(weightRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).watch();

  Future<int> insertWater(int timestamp, int ml) => into(waterRows).insert(WaterRowsCompanion.insert(timestamp: timestamp, ml: ml));

  Future<List<WaterRow>> allWater() => (select(waterRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).get();

  Stream<List<WaterRow>> watchWater() => (select(waterRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).watch();

  Future<int> insertWeight(int timestamp, double kg) =>
      into(weightRows).insert(WeightRowsCompanion.insert(timestamp: timestamp, kg: kg));

  Future<List<WeightRow>> allWeights() => (select(weightRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).get();

  Future<int> insertCustomFood(CustomFoodRowsCompanion row) => into(customFoodRows).insert(row);

  Future<List<CustomFoodRow>> allCustomFoods() => select(customFoodRows).get();

  Stream<List<CustomFoodRow>> watchCustomFoods() => select(customFoodRows).watch();

  Future<void> restoreMeals(List<MealRowsCompanion> rows) async {
    final existing = {for (final meal in await allMeals()) '${meal.timestamp}|${meal.name}'};
    for (final row in rows) {
      if (existing.add('${row.timestamp.value}|${row.name.value}')) {
        await into(mealRows).insert(row);
      }
    }
  }

  Future<void> unlockStage(String stage, int at) => into(stageDiscoveries).insert(
        StageDiscoveriesCompanion.insert(stage: stage, unlockedAt: at),
        mode: InsertMode.insertOrIgnore,
      );

  Future<List<StageDiscovery>> allStages() => select(stageDiscoveries).get();

  Future<void> unlockMilestone(String id, int at) => into(milestones).insert(
        MilestonesCompanion.insert(id: id, unlockedAt: at),
        mode: InsertMode.insertOrIgnore,
      );

  Future<List<Milestone>> allMilestones() => select(milestones).get();

  Future<void> unlockFinish(String id, int at) => into(cosmetics).insert(
        CosmeticsCompanion.insert(id: id, unlockedAt: at),
        mode: InsertMode.insertOrIgnore,
      );

  Future<List<Cosmetic>> allFinishes() => select(cosmetics).get();

  Future<void> restoreFasts(List<FastRowsCompanion> rows) async {
    final existing = {for (final fast in await allFasts()) fast.startMs};
    for (final row in rows) {
      if (existing.add(row.startMs.value)) await into(fastRows).insert(row);
    }
  }
}
