import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/domain/cuisine.dart';
import 'package:snapfast/domain/export.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/quiz.dart';
import 'package:snapfast/theme/palettes.dart';

void main() {
  test('dish search matches English names and export writes csv and json', () {
    final db = CuisineDb.parse('[{"c":"gulf","k":"dates","n":{"en":"Dates"},"g":24,"kcal":66,"p":0.4,"cb":18,"f":0},{"c":"gulf","k":"rice","n":{"en":"Rice"},"g":100,"kcal":180,"p":4,"cb":40,"f":1}]');
    expect(db.search('dat').single.english, 'Dates');
    expect(db.search('x'), isEmpty);

    final csv = LocalExport.mealsCsv([
      const MealRow(id: 1, timestamp: 0, name: 'Rice, bowl', calories: 180, proteinG: 4, carbsG: 40, fatG: 1, photoPath: null, withinWindow: true, source: 'manual', itemsJson: ''),
    ]);
    expect(csv, contains('time,name,kcal'));
    expect(csv, contains('"Rice, bowl"'));
    final water = LocalExport.waterCsv(const [
      WaterRow(id: 1, timestamp: 0, ml: 250),
    ]);
    expect(water, startsWith('time,ml\n'));
    expect(water, contains(',250'));

    final json = LocalExport.bundle(meals: const [], fasts: const [], water: const [], weights: const [], prefs: const {'protocol': '16:8'});
    expect(json, contains('"app":"SnapFast"'));
    expect(WeeklyNote.save('', DateTime(2026, 12, 2), 1, 2, 0), '2026-11-30:1:2:0');
  });

  test('bundled catalog covers 13 cuisines plus regional dishes', () {
    final national = File('assets/dishes.json').readAsStringSync();
    final regional = File('assets/regional_dishes.json').readAsStringSync();
    final db = CuisineDb.parse(national, regional);
    expect(db.dishes.length, greaterThanOrEqualTo(396 + 147));
    for (final id in CuisineDb.cuisines) {
      expect(db.dishes.where((d) => d.cuisine == id), isNotEmpty);
    }
    expect(db.catalog().keys, containsAll(['SA', 'IN', 'JP', 'PK']));
    final ranked = db.search('dates', regions: {'SA/Najd'});
    expect(ranked.first.country, 'SA');
    final veg = db.search('boston', blockedTags: CuisineDb.blockedTags({'vegetarian'}));
    expect(veg, isEmpty);
    expect(db.search('boston'), isNotEmpty);
  });

  test('palettes, quiz plan, and the free weekly repair', () {
    expect(SnapPalettes.ids, ['sage', 'rose', 'sand', 'indigo', 'lavender', 'ocean']);
    expect(SnapPalettes.resolve('ocean', dark: true).premium, isTrue);
    expect(SnapPalettes.resolve('sage', dark: false).fasting, isNot(SnapPalettes.resolve('sage', dark: true).fasting));
    expect(QuizPlanner.protocolFor('new'), '12:12');
    expect(QuizPlanner.protocolFor('some'), '14:10');
    expect(QuizPlanner.protocolFor('regular'), '16:8');
    final monday = DateTime(2026, 11, 30);
    expect(WeeklyRepair.left(WeeklyRepair.weekStart(monday), 1, monday), 0);
    expect(WeeklyRepair.left(WeeklyRepair.weekStart(monday), 1, monday.add(const Duration(days: 7))), 1);
    final kept = FastingEngine.markDay(
      day: DateTime(2026, 12, 1),
      meals: const [],
      settings: const FastingInput(),
      hideCalorieMiss: false,
      repairedDays: {20261201},
    );
    expect(kept, DayMark.good);
  });
}
