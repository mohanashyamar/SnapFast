import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapfast/data/db.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('a version 1 file gains later columns and keeps the meal', () async {
    final dir = await Directory.systemTemp.createTemp('snapfast-v1');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/v1.sqlite');
    final raw = sqlite3.open(file.path);
    raw.execute('PRAGMA user_version = 1');
    raw.execute('''CREATE TABLE meal_rows (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      timestamp INTEGER NOT NULL,
      name TEXT NOT NULL,
      calories INTEGER NOT NULL,
      protein_g REAL NOT NULL,
      carbs_g REAL NOT NULL,
      fat_g REAL NOT NULL,
      photo_path TEXT,
      within_window INTEGER NOT NULL DEFAULT 1,
      source TEXT NOT NULL DEFAULT 'manual',
      items_json TEXT NOT NULL DEFAULT ''
    )''');
    raw.execute('''CREATE TABLE fast_rows (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      start_ms INTEGER NOT NULL,
      end_ms INTEGER,
      target_hours INTEGER NOT NULL,
      protocol_id TEXT NOT NULL
    )''');
    raw.execute('CREATE TABLE water (id INTEGER PRIMARY KEY AUTOINCREMENT, timestamp INTEGER NOT NULL, ml INTEGER NOT NULL)');
    raw.execute('''CREATE TABLE weight_rows (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      timestamp INTEGER NOT NULL,
      kg REAL NOT NULL,
      source TEXT NOT NULL DEFAULT 'manual'
    )''');
    raw.execute('''CREATE TABLE custom_food_rows (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      grams INTEGER NOT NULL,
      kcal INTEGER NOT NULL,
      protein_g REAL NOT NULL,
      carbs_g REAL NOT NULL,
      fat_g REAL NOT NULL
    )''');
    raw.execute("INSERT INTO meal_rows (timestamp, name, calories, protein_g, carbs_g, fat_g) VALUES (5, 'Rice', 180, 4, 40, 1)");
    raw.execute("INSERT INTO fast_rows (start_ms, end_ms, target_hours, protocol_id) VALUES (10, 20, 16, '16:8')");
    raw.close();

    final db = SnapFastDb(NativeDatabase(file));
    addTearDown(db.close);
    expect(db.schemaVersion, 7);
    final meal = (await db.allMeals()).single;
    expect(meal.name, 'Rice');
    expect(meal.calories, 180);
    expect(meal.fiberG, 0);
    expect(meal.pinned, isFalse);
    final fast = (await db.allFasts()).single;
    expect(fast.note, '');
    final index = await db.customSelect("SELECT name FROM sqlite_master WHERE name = 'idx_fast_end'").get();
    expect(index, isNotEmpty);
    final checks = await db.allCheckIns();
    expect(checks, isEmpty);
  });

  test('a version 6 file gains the fast end index and keeps its rows', () async {
    final dir = await Directory.systemTemp.createTemp('snapfast-v6');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/v6.sqlite');
    final raw = sqlite3.open(file.path);
    raw.execute('PRAGMA user_version = 6');
    raw.execute('''CREATE TABLE meal_rows (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      timestamp INTEGER NOT NULL,
      name TEXT NOT NULL,
      calories INTEGER NOT NULL,
      protein_g REAL NOT NULL,
      carbs_g REAL NOT NULL,
      fat_g REAL NOT NULL,
      photo_path TEXT,
      within_window INTEGER NOT NULL DEFAULT 1,
      source TEXT NOT NULL DEFAULT 'manual',
      items_json TEXT NOT NULL DEFAULT '',
      pinned INTEGER NOT NULL DEFAULT 0,
      fiber_g REAL NOT NULL DEFAULT 0,
      sugar_g REAL NOT NULL DEFAULT 0,
      sodium_mg REAL NOT NULL DEFAULT 0
    )''');
    raw.execute('''CREATE TABLE fast_rows (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      start_ms INTEGER NOT NULL,
      end_ms INTEGER,
      target_hours INTEGER NOT NULL,
      protocol_id TEXT NOT NULL,
      feel TEXT,
      note TEXT NOT NULL DEFAULT ''
    )''');
    raw.execute('CREATE TABLE water (id INTEGER PRIMARY KEY AUTOINCREMENT, timestamp INTEGER NOT NULL, ml INTEGER NOT NULL)');
    raw.execute('''CREATE TABLE weight_rows (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      timestamp INTEGER NOT NULL,
      kg REAL NOT NULL,
      source TEXT NOT NULL DEFAULT 'manual'
    )''');
    raw.execute('''CREATE TABLE custom_food_rows (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      grams INTEGER NOT NULL,
      kcal INTEGER NOT NULL,
      protein_g REAL NOT NULL,
      carbs_g REAL NOT NULL,
      fat_g REAL NOT NULL,
      fiber_g REAL NOT NULL DEFAULT 0,
      sugar_g REAL NOT NULL DEFAULT 0,
      sodium_mg REAL NOT NULL DEFAULT 0
    )''');
    raw.execute('CREATE TABLE check_ins (id INTEGER PRIMARY KEY AUTOINCREMENT, timestamp INTEGER NOT NULL, kind TEXT NOT NULL, level INTEGER NOT NULL)');
    raw.execute('CREATE TABLE stage_discoveries (stage TEXT NOT NULL PRIMARY KEY, unlocked_at INTEGER NOT NULL)');
    raw.execute('CREATE TABLE milestones (id TEXT NOT NULL PRIMARY KEY, unlocked_at INTEGER NOT NULL)');
    raw.execute('CREATE TABLE cosmetics (id TEXT NOT NULL PRIMARY KEY, unlocked_at INTEGER NOT NULL)');
    raw.execute('CREATE TABLE measure_rows (id INTEGER PRIMARY KEY AUTOINCREMENT, timestamp INTEGER NOT NULL, kind TEXT NOT NULL, cm REAL NOT NULL)');
    raw.execute("INSERT INTO fast_rows (start_ms, end_ms, target_hours, protocol_id, note) VALUES (3, 9, 16, '16:8', 'kept')");
    raw.close();

    final db = SnapFastDb(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.allFasts()).single.note, 'kept');
    final index = await db.customSelect("SELECT name FROM sqlite_master WHERE name = 'idx_fast_end'").get();
    expect(index, isNotEmpty);
  });
}
