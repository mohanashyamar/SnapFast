import 'package:flutter_test/flutter_test.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/domain/feel_insight.dart';
import 'package:snapfast/domain/week_insight.dart';
import 'package:snapfast/domain/week_stats.dart';

void main() {
  test('the last hour of the autumn fall-back day stays inside the week', () {
    // 1 Nov 2026 is the US fall-back Sunday. In that zone the civil day is 25 hours,
    // so midnight plus 24 hours lands at 23:00 and drops 23:30. Calendar bounds keep it.
    final clock = DateTime(2026, 11, 1, 18);
    final late = DateTime(2026, 11, 1, 23, 30).millisecondsSinceEpoch;
    final lines = WeekDigest.summarize(
      clock: clock,
      days: 7,
      waterTarget: 100,
      fasts: [
        FastRow(id: 1, startMs: late, endMs: late + const Duration(hours: 1).inMilliseconds, targetHours: 16, protocolId: '16:8'),
      ],
      water: [WaterRow(id: 1, timestamp: late, ml: 150)],
      meals: [
        MealRow(
          id: 1,
          timestamp: late,
          name: 'Soup',
          calories: 200,
          proteinG: 10,
          carbsG: 20,
          fatG: 5,
          photoPath: null,
          withinWindow: true,
          source: 'manual',
          itemsJson: '',
        ),
      ],
    );
    expect(lines[0], 'Average fast 1.0 h across 1 fast.');
    expect(lines[1], 'Water goal met on 1 of 7 days.');
    expect(lines[2], isNot('No meals in this window.'));

    final felt = FeelInsight.line(
      fasts: [
        FastRow(id: 1, startMs: late, endMs: late + const Duration(hours: 16).inMilliseconds, targetHours: 16, protocolId: '16:8', feel: 'bright'),
      ],
      water: const [],
      waterTarget: 2000,
      gentle: false,
      faith: false,
      clock: clock,
    );
    expect(felt, contains('A few more noted days'));

    final insight = WeekInsight.line(
      notes: [
        (atMs: late, level: 4),
        (atMs: late, level: 4),
        (atMs: late, level: 4),
        (atMs: late, level: 4),
      ],
      mealTimes: const [],
      gentle: false,
      faith: false,
      clock: clock,
    );
    expect(insight, 'No clear pattern yet. These notes stay a quiet record.');

    final nextMidnight = DateTime(2026, 11, 2).millisecondsSinceEpoch;
    final after = WeekDigest.summarize(
      clock: clock,
      days: 7,
      waterTarget: 100,
      fasts: const [],
      water: [WaterRow(id: 2, timestamp: nextMidnight, ml: 500)],
      meals: const [],
    );
    expect(after[1], 'Water goal met on 0 of 7 days.');
  });
}
