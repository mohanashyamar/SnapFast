import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:snapfast/data/db.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/rhythm.dart';
import 'package:snapfast/platform/haptics.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('v3 rhythm tables sit beside existing meals', () async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    expect(db.schemaVersion, 3);
    await db.insertMeal(MealRowsCompanion.insert(timestamp: 1, name: 'Rice', calories: 100, proteinG: 1, carbsG: 1, fatG: 1));
    await db.customStatement('DROP TABLE stage_discoveries');
    await db.customStatement('DROP TABLE milestones');
    await db.customStatement('DROP TABLE cosmetics');
    final migrator = Migrator(db);
    await migrator.createTable(db.stageDiscoveries);
    await migrator.createTable(db.milestones);
    await migrator.createTable(db.cosmetics);
    expect((await db.allMeals()).single.name, 'Rice');
    await db.unlockStage('early', 5);
    await db.unlockMilestone('first_fast', 5);
    await db.unlockFinish('brushed', 5);
    expect((await db.allStages()).single.stage, 'early');
    expect((await db.allMilestones()).single.id, 'first_fast');
    expect((await db.allFinishes()).single.id, 'brushed');
  });

  test('gentle and faith guard the field guide and the path stays slate', () {
    expect(RhythmRules.stageVisible(Stage.ketosis, gentle: true, cap: true, faith: false), isFalse);
    expect(RhythmRules.stageVisible(Stage.autophagy, gentle: true, cap: true, faith: false), isFalse);
    expect(RhythmRules.stageVisible(Stage.fatBurn, gentle: true, cap: true, faith: false), isTrue);
    expect(RhythmRules.stageVisible(Stage.ketosis, gentle: false, cap: false, faith: true), isFalse);
    expect(RhythmRules.showHours(gentle: true, faith: false), isFalse);
    expect(RhythmRules.dayBrief(gentle: false, faith: false, eating: false, fastingOff: false, stage: Stage.fatBurn, restYesterday: true), RhythmRules.restCopy);
    expect(SnapTokens.pause, const Color(0xFF6B7785));
    expect(SnapTokens.pause, isNot(SnapTokens.error));
    final owned = <String>{};
    expect(RhythmRules.newlyEarned(faith: true, hadFast: true, goodThisWeek: 7, meals: 10, waterGoalDays: 7, already: owned), isEmpty);
    expect(owned, isEmpty);
    final earned = RhythmRules.newlyEarned(faith: false, hadFast: true, goodThisWeek: 7, meals: 10, waterGoalDays: 7, already: owned);
    expect(earned, ['first_fast', 'rhythm_week', 'meals_10', 'water_7']);
    expect(DialFinish.earnedBy('first_fast'), 'brushed');
    expect(HapticsService.allowed(enabled: true, reduceMotion: true), isFalse);
    expect(HapticsService.allowed(enabled: false, reduceMotion: false), isFalse);
    expect(HapticsService.allowed(enabled: true, reduceMotion: false), isTrue);
    final week = RhythmRules.week(
      marks: const [DayMark.good, DayMark.miss, DayMark.pause, DayMark.good, DayMark.good, DayMark.pause, DayMark.miss],
      days: [for (var i = 0; i < 7; i++) DateTime(2026, 12, i + 1)],
      gentle: true,
      faith: false,
    );
    expect(week.well.contains('3'), isFalse);
    final faith = RhythmRules.week(
      marks: const [DayMark.good, DayMark.miss],
      days: [DateTime(2026, 12, 1), DateTime(2026, 12, 2)],
      gentle: false,
      faith: true,
    );
    expect(faith.dates, ['2026-12-01']);
    expect(faith.well.contains('miss'), isFalse);
  });
}
