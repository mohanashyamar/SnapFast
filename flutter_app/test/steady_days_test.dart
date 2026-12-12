import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/steady_days.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/steady_days_strip.dart';

void main() {
  const settings = FastingInput();
  final monday = DateTime(2026, 12, 7);
  final days = [for (var i = 0; i < 7; i++) monday.add(Duration(days: i))];

  MealStamp kept(DateTime day) => MealStamp(
        timestampMs: DateTime(day.year, day.month, day.day, 13).millisecondsSinceEpoch,
        calories: 500,
        withinWindow: true,
      );

  MealStamp missed(DateTime day) => MealStamp(
        timestampMs: DateTime(day.year, day.month, day.day, 13).millisecondsSinceEpoch,
        calories: 500,
        withinWindow: false,
      );

  test('a kept day adds to the total and a miss does not take it away', () {
    final meals = [kept(days[0]), kept(days[1]), kept(days[2])];
    final today = DateTime(2026, 12, 9, 18);
    expect(
      SteadyDays.total(meals: meals, settings: settings, hideCalorieMiss: false, today: today, repairedDays: const {}),
      3,
    );
    final afterMiss = [...meals, missed(days[3])];
    expect(
      SteadyDays.total(meals: afterMiss, settings: settings, hideCalorieMiss: false, today: DateTime(2026, 12, 10, 18), repairedDays: const {}),
      3,
    );
  });

  test('one missed day in the week is a quiet rest and the run stays', () {
    final meals = [kept(days[0]), kept(days[1]), missed(days[2])];
    final today = DateTime(2026, 12, 9, 18);
    final raw = [
      for (final day in days)
        FastingEngine.markDay(day: day, meals: meals, settings: settings, hideCalorieMiss: false, now: today),
    ];
    final covered = SteadyDays.cover(days: days, marks: raw);
    expect(covered[2], DayMark.pause);
    expect(SteadyDays.coveredAny(raw, covered), isTrue);
    expect(SteadyDays.run(meals: meals, settings: settings, hideCalorieMiss: false, today: today, repairedDays: const {}), 2);
    expect(SteadyDays.total(meals: meals, settings: settings, hideCalorieMiss: false, today: today, repairedDays: const {}), 2);
  });

  test('a second miss starts a new run and leaves the total', () {
    final meals = [kept(days[0]), missed(days[1]), missed(days[2])];
    final today = DateTime(2026, 12, 9, 18);
    final raw = [
      for (final day in days)
        FastingEngine.markDay(day: day, meals: meals, settings: settings, hideCalorieMiss: false, now: today),
    ];
    final covered = SteadyDays.cover(days: days, marks: raw);
    expect(covered[1], DayMark.pause);
    expect(covered[2], DayMark.miss);
    expect(SteadyDays.total(meals: meals, settings: settings, hideCalorieMiss: false, today: today, repairedDays: const {}), 1);
    expect(SteadyDays.run(meals: meals, settings: settings, hideCalorieMiss: false, today: today, repairedDays: const {}), 0);
  });

  test('rest mode holds the run', () {
    // A second miss would start a new run. Rest mode leaves the kept day.
    final meals = [kept(days[0]), missed(days[1]), missed(days[2])];
    final today = DateTime(2026, 12, 9, 18);
    expect(
      SteadyDays.run(meals: meals, settings: settings, hideCalorieMiss: false, today: today, repairedDays: const {}),
      0,
    );
    expect(
      SteadyDays.run(
        meals: meals,
        settings: settings,
        hideCalorieMiss: false,
        today: today,
        repairedDays: const {},
        frozen: true,
      ),
      1,
    );
    expect(SteadyDays.total(meals: meals, settings: settings, hideCalorieMiss: false, today: today, repairedDays: const {}), 1);
  });

  test('steady copy stays free of loss language', () {
    final source = File('lib/domain/steady_days.dart').readAsStringSync() + File('lib/widgets/steady_days_strip.dart').readAsStringSync();
    for (final word in ['lost', 'broke', 'failed', 'reset', 'streak at risk']) {
      expect(source.toLowerCase().contains(word), isFalse, reason: word);
    }
    expect(SteadyCopy.rest, 'A rest day. Your days are safe.');
    expect(SnapTokens.pause, const Color(0xFF6B7785));
  });

  testWidgets('gentle steady days hide every digit', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SnapCanvas(
          dark: true,
          child: FTheme(
            data: SnapThemes.dark,
            child: const SteadyDaysStrip(
              total: 12,
              week: [DayMark.good, DayMark.pause, DayMark.empty, DayMark.empty, DayMark.empty, DayMark.empty, DayMark.upcoming],
              numbers: false,
              restCovered: true,
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('streak-count')), findsNothing);
    expect(find.text('Steady days'), findsOneWidget);
    expect(find.text('A rest day. Your days are safe.'), findsOneWidget);
    for (final widget in tester.widgetList<Text>(find.byType(Text))) {
      expect(RegExp(r'\d').hasMatch(widget.data ?? ''), isFalse, reason: widget.data);
    }
  });

  testWidgets('the total is shown when numbers are on', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SnapCanvas(
          dark: false,
          child: FTheme(
            data: SnapThemes.light,
            child: const SteadyDaysStrip(total: 12, week: [DayMark.good], numbers: true, restCovered: false),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('streak-count')), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
  });
}
