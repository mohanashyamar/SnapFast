import 'day.dart';
import 'fasting.dart';

class DialFinish {
  const DialFinish({
    required this.id,
    required this.label,
    required this.track,
    required this.bead,
  });

  final String id;
  final String label;
  final int track;
  final int bead;

  static const obsidian = DialFinish(
    id: 'obsidian',
    label: 'Obsidian',
    track: 0xFF1A2028,
    bead: 0xFF1FBF86,
  );
  static const brushed = DialFinish(
    id: 'brushed',
    label: 'Brushed',
    track: 0xFF2A313C,
    bead: 0xFFD5DCE3,
  );
  static const aurora = DialFinish(
    id: 'aurora',
    label: 'Aurora',
    track: 0xFF14242C,
    bead: 0xFF3CB4E8,
  );
  static const ember = DialFinish(
    id: 'ember',
    label: 'Ember',
    track: 0xFF2A2018,
    bead: 0xFFE0A84A,
  );
  static const all = [obsidian, brushed, aurora, ember];

  static DialFinish of(String id) =>
      all.firstWhere((f) => f.id == id, orElse: () => obsidian);

  static String? earnedBy(String milestone) => switch (milestone) {
    'first_fast' => brushed.id,
    'rhythm_week' => aurora.id,
    'meals_10' => ember.id,
    _ => null,
  };
}

class RhythmRules {
  const RhythmRules._();

  static const restCopy = 'Rest day. Picking up today is what counts.';
  static const milestones = [
    'first_fast',
    'rhythm_week',
    'meals_10',
    'water_7',
  ];

  static bool stageVisible(
    Stage stage, {
    required bool gentle,
    required bool cap,
    required bool faith,
  }) {
    if (faith) return false;
    if ((gentle || cap) && (stage == Stage.ketosis || stage == Stage.autophagy)) {
      return false;
    }
    return true;
  }

  static bool showHours({required bool gentle, required bool faith}) =>
      !gentle && !faith;

  static List<Stage> dialStages({
    required bool gentle,
    required bool cap,
    required bool faith,
  }) {
    if (faith) return const [Stage.fed, Stage.early];
    return [
      for (final stage in Stage.values)
        if (stageVisible(stage, gentle: gentle, cap: cap, faith: faith)) stage,
    ];
  }

  static String dayBrief({
    required bool gentle,
    required bool faith,
    required bool eating,
    required bool fastingOff,
    required Stage stage,
    required bool restYesterday,
  }) {
    if (restYesterday && !faith) return restCopy;
    if (fastingOff) return 'Fasting targets are off. A meal photo is enough.';
    if (gentle || faith) return eating ? 'Eating window is open.' : 'Fasting.';
    if (eating) return 'Eating window is open. A photo is enough.';
    return 'Fasting. ${stage.label} is the stage.';
  }

  static int lifetimeGood({
    required List<MealStamp> meals,
    required FastingInput settings,
    required bool hideCalorieMiss,
    required DateTime today,
    required Set<int> repairedDays,
    Set<DateTime> restDays = const {},
  }) {
    var count = 0;
    final start = DateTime(today.year, today.month, today.day);
    for (var i = 0; i < 400; i++) {
      final mark = FastingEngine.markDay(
        day: DayKey.shift(start, -i),
        meals: meals,
        settings: settings,
        hideCalorieMiss: hideCalorieMiss,
        repairedDays: repairedDays,
        restDays: restDays,
      );
      if (mark == DayMark.good) count++;
    }
    return count;
  }

  static ({String well, String pattern, String idea, List<String> dates}) week({
    required List<DayMark> marks,
    required List<DateTime> days,
    required bool gentle,
    required bool faith,
  }) {
    final dates = <String>[];
    var good = 0;
    for (var i = 0; i < marks.length && i < days.length; i++) {
      if (marks[i] == DayMark.good) {
        good++;
        final day = days[i];
        dates.add(
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
        );
      }
    }
    if (faith) {
      return (
        well: dates.isEmpty ? 'No logged dates this week.' : dates.join('\n'),
        pattern: '',
        idea: '',
        dates: dates,
      );
    }
    if (gentle) {
      return (
        well: good == 0 ? 'A quiet week.' : 'The filled stones are enough.',
        pattern: 'Meals and water tended to travel together.',
        idea: 'One photo at the main meal is a small plan for next week.',
        dates: dates,
      );
    }
    final well = good == 0
        ? 'A quiet week. Today is a fine place to begin.'
        : '${good == 1 ? '1 day' : '$good days'} kept a rhythm.';
    return (
      well: well,
      pattern: 'Meals and water tended to show up on the same days.',
      idea: 'One photo at the main meal is a small plan for next week.',
      dates: dates,
    );
  }

  static List<String> newlyEarned({
    required bool faith,
    required bool hadFast,
    required int goodThisWeek,
    required int meals,
    required int waterGoalDays,
    required Set<String> already,
  }) {
    if (faith) return const [];
    final next = <String>[];
    void consider(String id, bool ready) {
      if (ready && already.add(id)) next.add(id);
    }

    consider('first_fast', hadFast);
    consider('rhythm_week', goodThisWeek >= 7);
    consider('meals_10', meals >= 10);
    consider('water_7', waterGoalDays >= 7);
    return next;
  }
}
