import 'dart:io';

import 'package:flutter/services.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../debug_log.dart';
import '../domain/backup.dart';
import '../platform/health_log_hook.dart';
import 'meal_photos.dart';

part 'db.g.dart';

/// Moves a database file aside when it is not a SQLite file.
class DbFile {
  const DbFile._();

  static const magic = 'SQLite format 3';

  static Future<bool> quarantineIfCorrupt(File file) async {
    if (!file.existsSync()) return false;
    if (file.lengthSync() < magic.length) {
      await moveAside(file);
      return true;
    }
    final opened = file.openSync();
    try {
      final bytes = opened.readSync(magic.length);
      if (String.fromCharCodes(bytes) != magic) {
        await moveAside(file);
        return true;
      }
    } finally {
      opened.closeSync();
    }
    return false;
  }

  /// Moves an existing database into the new location when the new file is absent.
  static Future<void> migrate(File legacy, File next) async {
    if (legacy.path == next.path || !legacy.existsSync() || next.existsSync()) return;
    await next.parent.create(recursive: true);
    try {
      await legacy.rename(next.path);
    } catch (error) {
      debugNote('database', error);
      await legacy.copy(next.path);
      await legacy.delete();
    }
  }

  static File databaseFile({required bool ios, required Directory documents, required Directory support}) {
    return File(p.join((ios ? support : documents).path, 'snapfast.db'));
  }

  static Future<void> moveAside(File file) async {
    if (!file.existsSync()) return;
    final dest = File('${file.path}.corrupt-${DateTime.now().microsecondsSinceEpoch}');
    try {
      await file.rename(dest.path);
    } catch (error) {
      debugNote('database', error);
      try {
        await file.copy(dest.path);
        await file.delete();
      } catch (copyError) {
        debugNote('database', copyError);
      }
    }
  }
}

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
  RealColumn get fiberG => real().withDefault(const Constant(0))();
  RealColumn get sugarG => real().withDefault(const Constant(0))();
  RealColumn get sodiumMg => real().withDefault(const Constant(0))();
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

@DataClassName('CheckInRow')
class CheckIns extends Table {
  @override
  String get tableName => 'check_ins';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get timestamp => integer()();
  TextColumn get kind => text()();
  IntColumn get level => integer()();
}

class MeasureRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get timestamp => integer()();
  TextColumn get kind => text()();
  RealColumn get cm => real()();
}

class CustomFoodRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get grams => integer()();
  IntColumn get kcal => integer()();
  RealColumn get proteinG => real()();
  RealColumn get carbsG => real()();
  RealColumn get fatG => real()();
  RealColumn get fiberG => real().withDefault(const Constant(0))();
  RealColumn get sugarG => real().withDefault(const Constant(0))();
  RealColumn get sodiumMg => real().withDefault(const Constant(0))();
}

@DriftDatabase(tables: [MealRows, FastRows, WaterRows, WeightRows, CustomFoodRows, CheckIns, StageDiscoveries, Milestones, Cosmetics, MeasureRows])
class SnapFastDb extends _$SnapFastDb {
  SnapFastDb(super.e);

  SnapFastDb.memory() : super(NativeDatabase.memory());

  /// Schema 7 indexes open fasts so a resume lookup stays cheap.
  @override
  int get schemaVersion => 7;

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
          if (from < 5) await migrator.createTable(checkIns);
          if (from < 6) await _nutrientColumns(migrator);
          if (from < 7) await _fastEndIndex();
        },
      );

  Future<void> _rhythmTables(Migrator migrator) async {
    await migrator.createTable(stageDiscoveries);
    await migrator.createTable(milestones);
    await migrator.createTable(cosmetics);
  }

  Future<void> _phase6Columns(Migrator migrator) async {
    await _addColumn(migrator, mealRows, mealRows.pinned);
    await _addColumn(migrator, fastRows, fastRows.feel);
    await _addColumn(migrator, fastRows, fastRows.note);
  }

  Future<void> _nutrientColumns(Migrator migrator) async {
    if (await _hasTable(mealRows.actualTableName)) {
      await _addColumn(migrator, mealRows, mealRows.fiberG);
      await _addColumn(migrator, mealRows, mealRows.sugarG);
      await _addColumn(migrator, mealRows, mealRows.sodiumMg);
    }
    if (await _hasTable(customFoodRows.actualTableName)) {
      await _addColumn(migrator, customFoodRows, customFoodRows.fiberG);
      await _addColumn(migrator, customFoodRows, customFoodRows.sugarG);
      await _addColumn(migrator, customFoodRows, customFoodRows.sodiumMg);
    }
    if (!await _hasTable(measureRows.actualTableName)) await migrator.createTable(measureRows);
  }

  Future<void> _addColumn<T extends Table, D, C extends Object>(
    Migrator migrator,
    TableInfo<T, D> table,
    GeneratedColumn<C> column,
  ) async {
    if (!await _hasTable(table.actualTableName)) return;
    if (await _hasColumn(table.actualTableName, column.name)) return;
    await migrator.addColumn(table, column);
  }

  Future<bool> _hasColumn(String table, String name) async {
    final rows = await customSelect('PRAGMA table_info($table)').get();
    return rows.any((row) => row.read<String>('name') == name);
  }

  Future<bool> _hasTable(String name) async {
    final rows = await customSelect(
      'SELECT name FROM sqlite_master WHERE type = \'table\' AND name = ?',
      variables: [Variable.withString(name)],
    ).get();
    return rows.isNotEmpty;
  }

  Future<void> _indexes() async {
    await customStatement('CREATE INDEX IF NOT EXISTS idx_meal_timestamp ON meal_rows (timestamp)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_fast_start ON fast_rows (start_ms)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_water_timestamp ON water (timestamp)');
    await customStatement('CREATE INDEX IF NOT EXISTS idx_weight_timestamp ON weight_rows (timestamp)');
    await _fastEndIndex();
  }

  Future<void> _fastEndIndex() async {
    if (!await _hasTable(fastRows.actualTableName)) return;
    await customStatement('CREATE INDEX IF NOT EXISTS idx_fast_end ON fast_rows (end_ms)');
  }

  static Future<SnapFastDb> open() async {
    final documents = await getApplicationDocumentsDirectory();
    final ios = Platform.isIOS;
    final support = ios ? await getApplicationSupportDirectory() : documents;
    final file = DbFile.databaseFile(ios: ios, documents: documents, support: support);
    if (ios) {
      await DbFile.migrate(File(p.join(documents.path, 'snapfast.db')), file);
      try {
        const channel = MethodChannel('com.snapfast.app/ios_surface');
        await channel.invokeMethod<void>('excludeFromBackup', {'path': file.path});
      } catch (error) {
        debugNote('backup-exclude', error);
      }
    }
    await DbFile.quarantineIfCorrupt(file);
    try {
      final db = SnapFastDb(NativeDatabase(file));
      if (!await _quickCheck(db)) {
        await db.close();
        await DbFile.moveAside(file);
        return SnapFastDb(NativeDatabase(file));
      }
      return db;
    } catch (error) {
      debugNote('database', error);
      await DbFile.moveAside(file);
      return SnapFastDb(NativeDatabase(file));
    }
  }

  static Future<bool> _quickCheck(SnapFastDb db) async {
    final rows = await db.customSelect('PRAGMA quick_check').get();
    if (rows.isEmpty) return false;
    final value = rows.first.data.values.first;
    return value == 'ok';
  }

  Future<List<MealRow>> allMeals() => (select(mealRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).get();

  Stream<List<MealRow>> watchMeals() => (select(mealRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).watch();

  Future<int> insertMeal(MealRowsCompanion row) async {
    final id = await into(mealRows).insert(row);
    if (row.timestamp.present) noteHealthLog(HealthLogEvent(kind: 'meal', atMs: row.timestamp.value));
    return id;
  }

  Future<bool> replaceMeal(MealRow row) async {
    final ok = await update(mealRows).replace(row);
    if (ok) noteHealthLog(HealthLogEvent(kind: 'meal', atMs: row.timestamp));
    return ok;
  }

  /// Deletes the row. The photo file goes with it unless [keepPhoto] is set
  /// so an undo can put the same path back.
  Future<int> deleteMeal(int id, {bool keepPhoto = false}) async {
    final row = await (select(mealRows)..where((t) => t.id.equals(id))).getSingleOrNull();
    final removed = await (delete(mealRows)..where((t) => t.id.equals(id))).go();
    if (!keepPhoto) await MealPhotos.deleteIfOwned(row?.photoPath);
    if (row != null) noteHealthLog(HealthLogEvent(kind: 'meal', atMs: row.timestamp, removed: true));
    return removed;
  }

  Future<bool> replaceFast(FastRow row) async {
    final ok = await update(fastRows).replace(row);
    if (ok) noteHealthLog(HealthLogEvent(kind: 'fast', atMs: row.startMs));
    return ok;
  }

  Future<List<FastRow>> allFasts() => (select(fastRows)..orderBy([(t) => OrderingTerm.desc(t.startMs)])).get();

  Stream<List<FastRow>> watchFasts() => (select(fastRows)..orderBy([(t) => OrderingTerm.desc(t.startMs)])).watch();

  Future<int> insertFast(FastRowsCompanion row) async {
    final id = await into(fastRows).insert(row);
    if (row.startMs.present) noteHealthLog(HealthLogEvent(kind: 'fast', atMs: row.startMs.value));
    return id;
  }

  Future<int> deleteFast(int id) async {
    final existing = await (select(fastRows)..where((t) => t.id.equals(id))).getSingleOrNull();
    final removed = await (delete(fastRows)..where((t) => t.id.equals(id))).go();
    if (existing != null) noteHealthLog(HealthLogEvent(kind: 'fast', atMs: existing.startMs, removed: true));
    return removed;
  }

  Future<int> deleteWater(int id) async {
    final existing = await (select(waterRows)..where((t) => t.id.equals(id))).getSingleOrNull();
    final removed = await (delete(waterRows)..where((t) => t.id.equals(id))).go();
    if (existing != null) noteHealthLog(HealthLogEvent(kind: 'water', atMs: existing.timestamp, removed: true));
    return removed;
  }

  Future<int> deleteWeight(int id) async {
    final existing = await (select(weightRows)..where((t) => t.id.equals(id))).getSingleOrNull();
    final removed = await (delete(weightRows)..where((t) => t.id.equals(id))).go();
    if (existing != null) noteHealthLog(HealthLogEvent(kind: 'weight', atMs: existing.timestamp, removed: true));
    return removed;
  }

  /// Removes every row. Settings outside this database are left alone.
  Future<void> clearLocal() {
    return transaction(() async {
      for (final table in allTables) {
        await delete(table).go();
      }
    });
  }

  Stream<List<WeightRow>> watchWeights() => (select(weightRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).watch();

  Future<int> insertWater(int timestamp, int ml) async {
    final id = await into(waterRows).insert(WaterRowsCompanion.insert(timestamp: timestamp, ml: ml));
    noteHealthLog(HealthLogEvent(kind: 'water', atMs: timestamp));
    return id;
  }

  Future<List<WaterRow>> allWater() => (select(waterRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).get();

  Stream<List<WaterRow>> watchWater() => (select(waterRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).watch();

  Future<int> insertWeight(int timestamp, double kg, {String source = 'manual'}) async {
    final id = await into(weightRows).insert(WeightRowsCompanion.insert(
      timestamp: timestamp,
      kg: kg,
      source: source == 'manual' ? const Value.absent() : Value(source),
    ));
    noteHealthLog(HealthLogEvent(kind: 'weight', atMs: timestamp));
    return id;
  }

  Future<bool> replaceWeight(WeightRow row) async {
    final ok = await update(weightRows).replace(row);
    if (ok) noteHealthLog(HealthLogEvent(kind: 'weight', atMs: row.timestamp));
    return ok;
  }

  Future<List<WeightRow>> allWeights() => (select(weightRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).get();

  Future<int> insertCheckIn(int timestamp, String kind, int level) =>
      into(checkIns).insert(CheckInsCompanion.insert(timestamp: timestamp, kind: kind, level: level.clamp(1, 5)));

  Future<List<CheckInRow>> allCheckIns() => (select(checkIns)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).get();

  Stream<List<CheckInRow>> watchCheckIns() => (select(checkIns)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).watch();

  Future<int> insertCustomFood(CustomFoodRowsCompanion row) => into(customFoodRows).insert(row);

  Future<int> insertMeasure(int timestamp, String kind, double cm) =>
      into(measureRows).insert(MeasureRowsCompanion.insert(timestamp: timestamp, kind: kind, cm: cm));

  Future<int> deleteMeasure(int id) => (delete(measureRows)..where((t) => t.id.equals(id))).go();

  Future<List<MeasureRow>> allMeasures() => (select(measureRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).get();

  Stream<List<MeasureRow>> watchMeasures() => (select(measureRows)..orderBy([(t) => OrderingTerm.desc(t.timestamp)])).watch();

  Future<List<CustomFoodRow>> allCustomFoods() => select(customFoodRows).get();

  Stream<List<CustomFoodRow>> watchCustomFoods() => select(customFoodRows).watch();

  Future<void> restoreMeals(List<MealRowsCompanion> rows) async {
    final byKey = <String, MealRow>{for (final meal in await allMeals()) '${meal.timestamp}|${meal.name}': meal};
    for (final row in rows) {
      final key = '${row.timestamp.value}|${row.name.value}';
      final found = byKey[key];
      if (found == null) {
        final id = await into(mealRows).insert(row);
        byKey[key] = MealRow(
          id: id,
          timestamp: row.timestamp.value,
          name: row.name.value,
          calories: row.calories.value,
          proteinG: row.proteinG.value,
          carbsG: row.carbsG.value,
          fatG: row.fatG.value,
          withinWindow: row.withinWindow.present ? row.withinWindow.value : true,
          source: row.source.present ? row.source.value : 'manual',
          itemsJson: row.itemsJson.present ? row.itemsJson.value : '',
          pinned: row.pinned.present ? row.pinned.value : false,
        );
        continue;
      }
      final next = found.copyWith(
        calories: row.calories.value,
        proteinG: row.proteinG.value,
        carbsG: row.carbsG.value,
        fatG: row.fatG.value,
        withinWindow: row.withinWindow.present ? row.withinWindow.value : found.withinWindow,
        source: row.source.present ? row.source.value : found.source,
        itemsJson: row.itemsJson.present ? row.itemsJson.value : found.itemsJson,
        pinned: row.pinned.present ? row.pinned.value : found.pinned,
      );
      if (next != found) {
        await replaceMeal(next);
        byKey[key] = next;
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
    final byStart = <int, FastRow>{for (final fast in await allFasts()) fast.startMs: fast};
    for (final row in rows) {
      final found = byStart[row.startMs.value];
      if (found == null) {
        final id = await into(fastRows).insert(row);
        byStart[row.startMs.value] = FastRow(
          id: id,
          startMs: row.startMs.value,
          endMs: row.endMs.present ? row.endMs.value : null,
          targetHours: row.targetHours.value,
          protocolId: row.protocolId.value,
          feel: row.feel.present ? row.feel.value : null,
          note: row.note.present ? row.note.value : '',
        );
        continue;
      }
      final next = found.copyWith(
        endMs: row.endMs.present ? Value(row.endMs.value) : Value(found.endMs),
        targetHours: row.targetHours.value,
        protocolId: row.protocolId.value,
        feel: row.feel.present ? Value(row.feel.value) : Value(found.feel),
        note: row.note.present ? row.note.value : found.note,
      );
      if (next != found) {
        await replaceFast(next);
        byStart[row.startMs.value] = next;
      }
    }
  }

  Future<void> restoreWater(List<WaterRowsCompanion> rows) async {
    final existing = {for (final row in await allWater()) '${row.timestamp}|${row.ml}'};
    for (final row in rows) {
      if (existing.add('${row.timestamp.value}|${row.ml.value}')) {
        await into(waterRows).insert(row);
      }
    }
  }

  Future<void> restoreWeights(List<WeightRowsCompanion> rows) async {
    final byTime = <int, WeightRow>{for (final row in await allWeights()) row.timestamp: row};
    for (final row in rows) {
      final found = byTime[row.timestamp.value];
      final source = row.source.present ? row.source.value : 'manual';
      if (found == null) {
        final id = await into(weightRows).insert(row);
        byTime[row.timestamp.value] = WeightRow(id: id, timestamp: row.timestamp.value, kg: row.kg.value, source: source);
        continue;
      }
      final next = found.copyWith(kg: row.kg.value, source: source);
      if (next != found) {
        await replaceWeight(next);
        byTime[row.timestamp.value] = next;
      }
    }
  }

  /// Writes a validated backup. Matching meals and fasts keep their ids and gain any fields the file has.
  Future<void> restoreDocument(BackupDocument doc) async {
    await restoreMeals([
      for (final meal in doc.meals)
        MealRowsCompanion.insert(
          timestamp: meal['t']! as int,
          name: meal['name']! as String,
          calories: meal['kcal']! as int,
          proteinG: (meal['p']! as num).toDouble(),
          carbsG: (meal['c']! as num).toDouble(),
          fatG: (meal['f']! as num).toDouble(),
          fiberG: Value(((meal['fiber'] as num?) ?? 0).toDouble()),
          sugarG: Value(((meal['sugar'] as num?) ?? 0).toDouble()),
          sodiumMg: Value(((meal['sodium'] as num?) ?? 0).toDouble()),
          withinWindow: Value(meal['inWindow'] != false),
          source: Value(meal['src'] as String? ?? 'restore'),
          itemsJson: Value(meal['items'] as String? ?? ''),
          pinned: meal.containsKey('pinned') ? Value(meal['pinned'] == true) : const Value.absent(),
        ),
    ]);
    await restoreFasts([
      for (final fast in doc.fasts)
        FastRowsCompanion.insert(
          startMs: fast['start']! as int,
          endMs: fast.containsKey('end') ? Value(fast['end'] as int?) : const Value.absent(),
          targetHours: fast['target']! as int,
          protocolId: fast['protocol']! as String,
          feel: fast.containsKey('feel') ? Value(fast['feel'] as String?) : const Value.absent(),
          note: fast.containsKey('note') ? Value(fast['note'] as String? ?? '') : const Value.absent(),
        ),
    ]);
    await restoreWater([
      for (final drop in doc.water) WaterRowsCompanion.insert(timestamp: drop['t']! as int, ml: drop['ml']! as int),
    ]);
    await restoreWeights([
      for (final row in doc.weights)
        WeightRowsCompanion.insert(
          timestamp: row['t']! as int,
          kg: (row['kg']! as num).toDouble(),
          source: Value(row['src'] as String? ?? 'manual'),
        ),
    ]);
  }
}
