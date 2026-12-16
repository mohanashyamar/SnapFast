import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/export.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/pebbles.dart';
import 'package:snapfast/domain/week_reflection.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  const entry = WeekReflection(
    weekKey: '2026-12-07',
    good: 'Sleep',
    hard: 'The schedule',
    intention: 'More water',
    note: 'A calm week; with a colon: kept.',
  );

  const quietFacts = PebbleFacts(
    hadFast: false,
    meals: 0,
    steadyTotal: 0,
    goodThisWeek: 0,
    waterGoalDays: 0,
    rested: false,
    cameBack: false,
    plansKept: 0,
    reflected: true,
    stretchDone: false,
    cheered: false,
  );

  test('a chosen evening is stored without earning the pebble', () {
    expect(WeekReflectionBook.weekdayOf(''), DateTime.sunday);
    expect(WeekReflectionBook.eveningName(DateTime.sunday), 'Sunday evening');
    final dayOnly = WeekReflectionBook.setWeekday('', DateTime.wednesday);
    expect(WeekReflectionBook.weekdayOf(dayOnly), DateTime.wednesday);
    expect(WeekReflectionBook.entries(dayOnly), isEmpty);
    expect(WeekReflectionBook.earned(dayOnly), isFalse);
    expect(WeekReflectionBook.earned(''), isFalse);
    expect(WeekReflectionBook.earned('2026-11-30:1:2:0'), isTrue);
  });

  test('a saved look-back round-trips and keeps the journal note', () {
    final withDay = WeekReflectionBook.setWeekday('', DateTime.thursday);
    final saved = WeekReflectionBook.save(withDay, entry);
    final again = WeekReflectionBook.entries(saved).single;
    expect(again.good, 'Sleep');
    expect(again.hard, 'The schedule');
    expect(again.intention, 'More water');
    expect(again.note, 'A calm week; with a colon: kept.');
    expect(WeekReflectionBook.weekdayOf(saved), DateTime.thursday);
    expect(WeekReflectionBook.earned(saved), isTrue);
    expect(WeekReflectionBook.hasWeek(saved, '2026-12-07'), isTrue);

    final legacy = WeeklyNote.save(saved, DateTime(2026, 12, 2), 1, 2, 0);
    expect(legacy, contains('2026-11-30:1:2:0'));
    expect(WeekReflectionBook.entries(legacy).single.note, entry.note);
    expect(WeekReflectionBook.weekdayOf(legacy), DateTime.thursday);

    final replaced = WeekReflectionBook.save(legacy, const WeekReflection(weekKey: '2026-12-07', good: 'Quiet', hard: '', intention: '', note: ''));
    expect(WeekReflectionBook.entries(replaced).single.good, 'Quiet');
    expect(replaced, contains('2026-11-30:1:2:0'));

    final blank = WeekReflectionBook.save(saved, const WeekReflection(weekKey: '2026-12-14', good: '   ', hard: '', intention: '', note: '  '));
    expect(WeekReflectionBook.entries(blank), hasLength(1));
  });

  test('the newest look-backs stay and an empty week does not count', () {
    var raw = '';
    for (var i = 0; i < 30; i++) {
      final day = i.toString().padLeft(2, '0');
      raw = WeekReflectionBook.save(raw, WeekReflection(weekKey: '2026-01-$day', good: 'Sleep', hard: '', intention: '', note: ''));
    }
    final kept = WeekReflectionBook.entries(raw);
    expect(kept, hasLength(WeekReflectionBook.maxKept));
    expect(kept.first.weekKey, '2026-01-29');
    expect(kept.last.weekKey, '2026-01-06');
    expect(WeekReflectionBook.save('', const WeekReflection(weekKey: 'not-a-week', good: 'Sleep', hard: '', intention: '', note: '')), isEmpty);
  });

  test('the offer is Sunday evening until this week is saved', () {
    final morning = DateTime(2026, 12, 13, 17, 59);
    final evening = DateTime(2026, 12, 13, 18);
    final monday = DateTime(2026, 12, 14, 19);
    expect(morning.weekday, DateTime.sunday);
    expect(WeekReflectionBook.offer(now: morning, raw: ''), isFalse);
    expect(WeekReflectionBook.offer(now: evening, raw: ''), isTrue);
    expect(WeekReflectionBook.offer(now: monday, raw: ''), isFalse);
    final moved = WeekReflectionBook.setWeekday('', DateTime.monday);
    expect(WeekReflectionBook.offer(now: monday, raw: moved), isTrue);
    final saved = WeekReflectionBook.save('', const WeekReflection(weekKey: '2026-12-07', good: 'Sleep', hard: '', intention: '', note: ''));
    expect(WeekReflectionBook.weekKeyFor(evening), '2026-12-07');
    expect(WeekReflectionBook.offer(now: evening, raw: saved), isFalse);
    expect(WeekReflectionBook.listTitle(WeekReflectionBook.entries(saved).single, now: evening, gentle: false), 'Week of 7 Dec');
    expect(WeekReflectionBook.listTitle(WeekReflectionBook.entries(saved).single, now: evening, gentle: true), 'This week');
    expect(WeekReflectionBook.listTitle(const WeekReflection(weekKey: '2026-11-30', good: 'Quiet', hard: '', intention: '', note: ''), now: evening, gentle: true), 'An earlier week');
  });

  test('the week summary counts kept days, rest, plan fasts, snaps, and water', () {
    final clock = DateTime(2026, 12, 13, 19);
    const settings = Settings();
    final monday = DateTime(2026, 12, 7, 13);
    final wednesday = DateTime(2026, 12, 9, 13);
    final fastStart = DateTime(2026, 12, 8, 20);
    final glance = WeekGlance.compute(
      clock: clock,
      meals: [
        MealStamp(timestampMs: monday.millisecondsSinceEpoch, calories: 400, withinWindow: true),
        MealStamp(timestampMs: wednesday.millisecondsSinceEpoch, calories: 500, withinWindow: true),
      ],
      fasts: [
        (startMs: fastStart.millisecondsSinceEpoch, endMs: fastStart.add(const Duration(hours: 16)).millisecondsSinceEpoch, targetHours: 16),
        (startMs: fastStart.millisecondsSinceEpoch, endMs: fastStart.add(const Duration(hours: 10)).millisecondsSinceEpoch, targetHours: 16),
      ],
      water: [
        (timestamp: monday.millisecondsSinceEpoch, ml: 1500),
        (timestamp: monday.millisecondsSinceEpoch, ml: 1000),
        (timestamp: wednesday.millisecondsSinceEpoch, ml: 200),
      ],
      fasting: settings.fasting,
      hideCalorieMiss: false,
      restDays: {DateTime(2026, 12, 11)},
      repairedDays: const {},
      waterTarget: 2500,
    );
    expect(glance.span, 7);
    expect(glance.kept, 2);
    expect(glance.rest, 1);
    expect(glance.plansMet, 1);
    expect(glance.meals, 2);
    expect(glance.waterDays, 1);
    expect(glance.dots, [WeekDot.kept, WeekDot.open, WeekDot.kept, WeekDot.open, WeekDot.rest, WeekDot.open, WeekDot.open]);
    final shown = glance.lines(gentle: false);
    expect(shown.map((line) => line.value).toList(), ['2', '1', '1', '2', '1']);
    expect(shown.every((line) => line.quiet == false), isTrue);
    final words = glance.lines(gentle: true);
    expect(words.map((line) => line.value).toList(), ['A steady week', 'a few', 'a few', 'a few', 'a few']);
    for (final line in words) {
      expect(RegExp(r'\d').hasMatch(line.value), isFalse, reason: line.id);
    }
  });

  test('gentle words hide digits and a zero stays quiet', () {
    const empty = WeekGlance(kept: 0, rest: 0, plansMet: 0, meals: 0, waterDays: 0, span: 7);
    final lines = empty.lines(gentle: true);
    expect(lines.map((line) => line.value).toList(), ['A quiet stretch', 'none', 'none', 'none', 'none']);
    expect(lines.every((line) => line.quiet), isTrue);
    final full = const WeekGlance(kept: 7, rest: 5, plansMet: 6, meals: 8, waterDays: 6, span: 7).lines(gentle: true);
    expect(full.map((line) => line.value).toList(), ['A steady week', 'most days', 'many', 'many', 'most days']);
    final some = const WeekGlance(kept: 4, rest: 3, plansMet: 3, meals: 4, waterDays: 4, span: 7).lines(gentle: true);
    expect(some.first.value, 'A steady week');
    expect(some[2].value, 'a handful');
    final standard = empty.lines(gentle: false);
    expect(standard.first.value, '0');
    expect(standard.first.quiet, isTrue);
    expect(SnapTokens.pause, const Color(0xFF6B7785));
    expect(SnapTokens.pause, isNot(SnapTokens.error));
  });

  test('the first saved look-back is the reflected pebble, and faith stays quiet', () {
    final saved = WeekReflectionBook.save('', const WeekReflection(weekKey: '2026-12-07', good: 'People', hard: '', intention: '', note: ''));
    expect(WeekReflectionBook.earned(saved), isTrue);
    expect(PebbleBook.newlyEarned(faith: false, facts: quietFacts, already: {}), ['reflected']);
    expect(PebbleBook.newlyEarned(faith: true, facts: quietFacts, already: {}), isEmpty);
    final today = File('lib/features/today_screen.dart').readAsStringSync();
    expect(today, contains('WeekReflectionBook.earned(settings.reflection)'));
    final me = File('lib/features/me_screen.dart').readAsStringSync();
    expect(me, contains('ReflectionEntry'));
    final router = File('lib/router.dart').readAsStringSync();
    expect(router, contains("path: 'reflection'"));
    expect(router, contains("path: 'write'"));
  });

  test('reflection copy stays humble and has no religious imagery', () {
    final source = File('lib/domain/week_reflection.dart').readAsStringSync() + File('lib/features/reflection_pages.dart').readAsStringSync();
    final lower = source.toLowerCase().replaceAll('shouldrepaint', '');
    for (final word in ['lost', 'broke', 'failed', 'streak', 'should', 'must', 'medical', 'doctor', 'ketosis', 'mosque', 'church', 'crescent', 'prayer', 'blessed', 'ramadan', 'guilt', 'shame', 'missed']) {
      expect(lower.contains(word), isFalse, reason: word);
    }
    expect(source.contains('SnapTokens.error'), isFalse);
    expect(source.contains('0xFFE'), isFalse);
    expect(source.contains('SnapTokens.pause'), isTrue);
  });
}
