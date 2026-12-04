import 'package:flutter_test/flutter_test.dart';

import 'package:snapfast/domain/fasting.dart';

void main() {
  test('stages follow SnapFast hour marks', () {
    expect(FastingEngine.stageAt(0), Stage.fed);
    expect(FastingEngine.stageAt(3.9), Stage.fed);
    expect(FastingEngine.stageAt(4), Stage.early);
    expect(FastingEngine.stageAt(12), Stage.fatBurn);
    expect(FastingEngine.stageAt(18), Stage.ketosis);
    expect(FastingEngine.stageAt(24), Stage.autophagy);
  });

  test('gentle support caps long protocols and hides calorie misses', () {
    const gentle = FastingInput(protocolId: 'OMAD', gentleSupport: true);
    expect(FastingEngine.fastHours(gentle), 14);
    expect(FastingEngine.protocolAllowed(Protocol.omad, gentleSupport: true), isFalse);
    expect(FastingEngine.protocolAllowed(Protocol.fiveTwo, gentleSupport: true), isFalse);
    expect(FastingEngine.protocolAllowed(Protocol.p16, gentleSupport: true), isTrue);

    final day = DateTime(2026, 6, 2);
    final meals = [MealStamp(timestampMs: day.add(const Duration(hours: 13)).millisecondsSinceEpoch, calories: 4000, withinWindow: true)];
    expect(
      FastingEngine.markDay(day: day, meals: meals, settings: const FastingInput(calorieTarget: 1800), hideCalorieMiss: true),
      DayMark.good,
    );
    expect(
      FastingEngine.markDay(day: day, meals: meals, settings: const FastingInput(calorieTarget: 1800), hideCalorieMiss: false),
      DayMark.miss,
    );
  });

  test('empty days pause a streak and a window miss stops it', () {
    final today = DateTime(2026, 6, 4);
    final yesterday = today.subtract(const Duration(days: 1));
    final before = today.subtract(const Duration(days: 2));
    final meals = [
      MealStamp(timestampMs: before.add(const Duration(hours: 13)).millisecondsSinceEpoch, calories: 500, withinWindow: true),
      MealStamp(timestampMs: today.add(const Duration(hours: 13)).millisecondsSinceEpoch, calories: 500, withinWindow: false),
    ];
    expect(
      FastingEngine.markDay(day: yesterday, meals: meals, settings: const FastingInput(), hideCalorieMiss: false),
      DayMark.empty,
    );
    expect(FastingEngine.streak(meals: meals, settings: const FastingInput(), hideCalorieMiss: false, today: today), 0);
    final kept = [
      MealStamp(timestampMs: before.add(const Duration(hours: 13)).millisecondsSinceEpoch, calories: 500, withinWindow: true),
      MealStamp(timestampMs: yesterday.add(const Duration(hours: 13)).millisecondsSinceEpoch, calories: 500, withinWindow: true),
    ];
    expect(FastingEngine.streak(meals: kept, settings: const FastingInput(), hideCalorieMiss: false, today: today), 2);
  });

  test('pregnancy turns fasting targets off', () {
    final status = FastingEngine.status(const FastingInput(pregnant: true), DateTime(2026, 6, 2, 8));
    expect(status.fastingOff, isTrue);
    expect(status.inEatingWindow, isTrue);
  });

  test('manual fast uses the start time', () {
    final start = DateTime(2026, 6, 2, 8);
    final status = FastingEngine.status(
      FastingInput(activeFastStartMs: start.millisecondsSinceEpoch, protocolId: '16:8'),
      start.add(const Duration(hours: 5)),
    );
    expect(status.manualFast, isTrue);
    expect(FastingEngine.stageAt(FastingEngine.elapsedHours(status, start.add(const Duration(hours: 5)))), Stage.early);
  });
}
