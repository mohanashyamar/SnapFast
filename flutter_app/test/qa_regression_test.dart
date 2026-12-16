import 'package:flutter_test/flutter_test.dart';
import 'package:snapfast/domain/body_log.dart';
import 'package:snapfast/domain/challenges.dart';
import 'package:snapfast/domain/day.dart';
import 'package:snapfast/domain/fast_import.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/pebbles.dart';
import 'package:snapfast/domain/prayer.dart';
import 'package:snapfast/domain/rhythm.dart';
import 'package:snapfast/domain/steady_days.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('suhoor keeps the city wall clock on a daylight-saving morning', () {
    final times = PrayerCalc.day(DateTime(2026, 11, 1), City.byId('Dubai'));
    expect(times.suhoorEnds.hour, 5);
    expect(times.iftar.hour, 17);
  });

  test(
    'a civil morning in India keeps the same Hijri day as that afternoon',
    () {
      final kolkata = tz.getLocation('Asia/Kolkata');
      final morning = tz.TZDateTime(kolkata, 2026, 3, 20, 1, 30);
      final afternoon = tz.TZDateTime(kolkata, 2026, 3, 20, 18);
      expect(Hijri.day(morning), Hijri.day(afternoon));
      expect(Hijri.month(morning), Hijri.month(afternoon));
    },
  );

  test('the pound message only names weights the checker accepts', () {
    final copy = BodyLog.invalidCopy(calm: false, unit: WeightUnit.lb);
    final match = RegExp(r'from (\d+) to (\d+) lb').firstMatch(copy);
    expect(match, isNotNull);
    final low = int.parse(match!.group(1)!);
    final high = int.parse(match.group(2)!);
    expect(BodyLog.valid(low.toDouble(), WeightUnit.lb), isTrue, reason: copy);
    expect(BodyLog.valid(high.toDouble(), WeightUnit.lb), isTrue, reason: copy);
    expect(BodyLog.valid((low - 1).toDouble(), WeightUnit.lb), isFalse);
    expect(BodyLog.valid((high + 1).toDouble(), WeightUnit.lb), isFalse);
    expect(BodyLog.valid(30, WeightUnit.kg), isTrue);
    expect(BodyLog.valid(300, WeightUnit.kg), isTrue);
  });

  test('an imported clock or slash date that cannot exist is dropped', () {
    expect(
      FastImport.parse('Date,Start,End\n13/2/2026,08:00,20:00\n'),
      isEmpty,
    );
    expect(
      FastImport.parse('Date,Start,End\n1/32/2026,08:00,20:00\n'),
      isEmpty,
    );
    expect(FastImport.parse('Date,Start,End\n1/2/2026,25:00,08:00\n'), isEmpty);
    expect(FastImport.parse('Date,Start,End\n1/2/2026,08:60,20:00\n'), isEmpty);
    final kept = FastImport.parse('Date,Start,End\n1/2/2026,20:00,08:00\n');
    expect(kept, hasLength(1));
    expect(kept.single.start, DateTime(2026, 1, 2, 20));
    expect(kept.single.end, DateTime(2026, 1, 3, 8));
    final acrossFallback = FastImport.parse(
      'Date,Start,End\n11/1/2026,20:00,01:00\n',
    );
    expect(acrossFallback, hasLength(1));
    expect(acrossFallback.single.end, DateTime(2026, 11, 2, 1));
  });

  test('a repaired miss stays in the streak', () {
    final today = DateTime(2026, 6, 3, 18);
    final miss = DateTime(2026, 6, 2, 13);
    final kept = DateTime(2026, 6, 1, 13);
    final meals = [
      MealStamp(
        timestampMs: miss.millisecondsSinceEpoch,
        calories: 500,
        withinWindow: false,
      ),
      MealStamp(
        timestampMs: kept.millisecondsSinceEpoch,
        calories: 500,
        withinWindow: true,
      ),
    ];
    expect(
      FastingEngine.streak(
        meals: meals,
        settings: const FastingInput(),
        hideCalorieMiss: true,
        today: today,
        repairedDays: {20260602},
      ),
      2,
    );
  });

  test('the next window keeps its clock after the fall-back', () {
    final now = DateTime(2026, 11, 1, 22);
    final status = FastingEngine.status(
      const FastingInput(protocolId: '16:8', eatingStartMinute: 60),
      now,
    );
    expect(status.inEatingWindow, isFalse);
    expect(status.nextChange, DateTime(2026, 11, 2, 1));
    final fiveTwo = FastingEngine.status(
      const FastingInput(protocolId: '5:2'),
      DateTime(2026, 11, 1, 10),
    );
    expect(fiveTwo.nextChange, DateTime(2026, 11, 2));
  });

  test('a stretch finishes on its last civil day across the fall-back', () {
    final plan = GentleChallenge.begin(
      kind: ChallengeKind.water,
      days: 7,
      start: DateTime(2026, 11, 1),
    ).encode();
    expect(PebbleBook.stretchDone(plan, DateTime(2026, 11, 6, 23)), isFalse);
    expect(PebbleBook.stretchDone(plan, DateTime(2026, 11, 7, 0, 30)), isTrue);
  });

  test(
    'a kept day on the spring-forward date still counts toward lifetime days',
    () {
      final today = DateTime(2026, 3, 10, 18);
      final meals = [
        MealStamp(
          timestampMs: DateTime(2026, 3, 8, 12).millisecondsSinceEpoch,
          calories: 500,
          withinWindow: true,
        ),
      ];
      expect(
        RhythmRules.lifetimeGood(
          meals: meals,
          settings: const FastingInput(),
          hideCalorieMiss: false,
          today: today,
          repairedDays: const {},
        ),
        1,
      );
    },
  );

  test('chart columns keep the civil day that holds the meal across spring-forward', () {
    final clock = DateTime(2026, 3, 10, 15);
    final march8 = DateTime(2026, 3, 8, 12).millisecondsSinceEpoch;
    final totals = DayKey.sum([(ms: march8, value: 8)], clock, 5);
    expect(totals, contains(8));
    expect(totals.where((value) => value == 8), hasLength(1));
  });

  test(
    'a kept day is not counted twice when the week crosses the fall-back',
    () {
      final today = DateTime(2026, 11, 2, 18);
      final meals = [
        MealStamp(
          timestampMs: DateTime(2026, 11, 1, 12).millisecondsSinceEpoch,
          calories: 500,
          withinWindow: true,
        ),
      ];
      expect(
        SteadyDays.total(
          meals: meals,
          settings: const FastingInput(),
          hideCalorieMiss: false,
          today: today,
          repairedDays: const {},
        ),
        1,
      );
    },
  );

  test(
    'a 7-day challenge ends on the seventh civil day across spring-forward',
    () {
      final challenge = GentleChallenge.begin(
        kind: ChallengeKind.water,
        days: 7,
        start: DateTime(2026, 3, 8),
      );
      expect(challenge.inRange(DateTime(2026, 3, 8)), isTrue);
      expect(challenge.inRange(DateTime(2026, 3, 14)), isTrue);
      expect(challenge.inRange(DateTime(2026, 3, 15)), isFalse);
    },
  );

  test('Monday-start week is seven distinct civil days', () {
    final week = FastingEngine.calendarWeek(DateTime(2026, 3, 10, 15));
    expect(week, hasLength(7));
    final keys = week.map(DayKey.of).toList();
    expect(keys.toSet(), hasLength(7));
    expect(keys.first, DayKey.of(DateTime(2026, 3, 9)));
    expect(keys.last, DayKey.of(DateTime(2026, 3, 15)));
  });
}
