import 'challenges.dart';
import 'day.dart';
import 'fasting.dart';
import 'steady_days.dart';

/// One kept moment. A quiet day never takes a pebble back.
class Pebble {
  const Pebble({
    required this.id,
    required this.title,
    required this.gentle,
    required this.line,
    required this.waiting,
  });

  final String id;
  final String title;

  /// Number-free line for Gentle mode.
  final String gentle;
  final String line;
  final String waiting;

  String spoken({required bool calm, required bool earned}) {
    if (calm) return earned ? gentle : waiting;
    return earned ? '$title. $line' : '$title. $waiting';
  }
}

/// Facts the shelf can see. Counts are totals, never an unbroken run.
class PebbleFacts {
  const PebbleFacts({
    required this.hadFast,
    required this.meals,
    required this.steadyTotal,
    required this.goodThisWeek,
    required this.waterGoalDays,
    required this.rested,
    required this.cameBack,
    required this.plansKept,
    required this.reflected,
    required this.stretchDone,
    required this.cheered,
  });

  final bool hadFast;
  final int meals;
  final int steadyTotal;
  final int goodThisWeek;
  final int waterGoalDays;
  final bool rested;
  final bool cameBack;
  final int plansKept;
  final bool reflected;
  final bool stretchDone;
  final bool cheered;
}

/// Fourteen pebbles. The first four ids are the ones that already unlock dial finishes.
class PebbleBook {
  const PebbleBook._();

  static const all = <Pebble>[
    Pebble(
      id: 'first_fast',
      title: 'First Light',
      gentle: 'A first fast',
      line: 'A first fast, kept.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'first_plate',
      title: 'First Plate',
      gentle: 'A first snap',
      line: 'A first meal, snapped.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'three_days',
      title: 'Three Days',
      gentle: 'A few days',
      line: 'Three kept days. They stay.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'rhythm_week',
      title: 'Rhythm Week',
      gentle: 'A steady week',
      line: 'Seven kept days in a week.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'water_7',
      title: 'Water Week',
      gentle: 'Water, kept',
      line: 'Water, kept for a week.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'meals_10',
      title: 'Ten Snaps',
      gentle: 'A good handful',
      line: 'Ten meals, snapped.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'rested_well',
      title: 'Rested Well',
      gentle: 'Rest is progress',
      line: 'Rest is part of the rhythm.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'came_back',
      title: 'Came Back',
      gentle: 'Welcome back',
      line: 'You came back. The days stayed.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'plan_kept',
      title: 'Plan Kept',
      gentle: 'As planned',
      line: 'Four fasts, each as you planned.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'steady_month',
      title: 'Steady Month',
      gentle: 'A steady month',
      line: 'Thirty kept days. They stay.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'reflected',
      title: 'Reflected',
      gentle: 'A look back',
      line: 'A look back at the week.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'gentle_stretch',
      title: 'Gentle Stretch',
      gentle: 'A gentle stretch',
      line: 'A stretch you finished.',
      waiting: 'Still ahead.',
    ),
    Pebble(
      id: 'circle_friend',
      title: 'Circle Friend',
      gentle: 'A kind word',
      line: 'A kind word, sent.',
      waiting: 'A kind word, when a circle is here.',
    ),
    Pebble(
      id: 'season',
      title: 'Season',
      gentle: 'A long season',
      line: 'A hundred kept days. They stay.',
      waiting: 'Still ahead.',
    ),
  ];

  static Pebble? byId(String id) {
    for (final pebble in all) {
      if (pebble.id == id) return pebble;
    }
    return null;
  }

  /// A fast counts when it meets the plan. A longer fast is not a separate pebble.
  static int plansKept(
    Iterable<({int startMs, int? endMs, int targetHours})> fasts,
  ) {
    var count = 0;
    for (final fast in fasts) {
      final end = fast.endMs;
      if (end == null || fast.targetHours <= 0) continue;
      final hours = (end - fast.startMs) / 3600000;
      if (hours + 0.05 >= fast.targetHours) count++;
    }
    return count;
  }

  /// Three quiet days, then a kept day. Rest counts as time away.
  static bool cameBack(List<DayMark> marks) {
    var away = 0;
    for (final mark in marks) {
      if (mark == DayMark.good) {
        if (away >= 3) return true;
        away = 0;
      } else if (mark == DayMark.empty || mark == DayMark.upcoming) {
        continue;
      } else {
        away++;
      }
    }
    return false;
  }

  static bool rested({
    required List<DayMark> raw,
    required List<DayMark> covered,
    required bool restMode,
    required bool markedRest,
  }) {
    return restMode || markedRest || SteadyDays.coveredAny(raw, covered);
  }

  /// A cheer counts only when the circle actually received it.
  /// A queued cheer stays locked, on the existing waiting line.
  static bool cheerCounts({required bool offline, bool pending = false}) => !offline && !pending;

  /// The last day of a started stretch has arrived. A pause does not block it.
  static bool stretchDone(String plan, DateTime today) {
    if (plan.isEmpty) return false;
    try {
      final challenge = GentleChallenge.decode(plan);
      if (challenge == null) return false;
      final last = DayKey.shift(challenge.startDay, challenge.days - 1);
      final now = DateTime(today.year, today.month, today.day);
      return !now.isBefore(last);
    } catch (_) {
      return false;
    }
  }

  /// New ids only. Anything already stored stays, including after a missed day.
  static List<String> newlyEarned({
    required bool faith,
    required PebbleFacts facts,
    required Set<String> already,
  }) {
    if (faith) return const [];
    final owned = {...already};
    final next = <String>[];
    void consider(String id, bool ready) {
      if (ready && owned.add(id)) next.add(id);
    }

    consider('first_fast', facts.hadFast);
    consider('first_plate', facts.meals >= 1);
    consider('three_days', facts.steadyTotal >= 3);
    consider('rhythm_week', facts.goodThisWeek >= 7);
    consider('water_7', facts.waterGoalDays >= 7);
    consider('meals_10', facts.meals >= 10);
    consider('rested_well', facts.rested);
    consider('came_back', facts.cameBack);
    consider('plan_kept', facts.plansKept >= 4);
    consider('steady_month', facts.steadyTotal >= 30);
    consider('reflected', facts.reflected);
    consider('gentle_stretch', facts.stretchDone);
    consider('circle_friend', facts.cheered);
    consider('season', facts.steadyTotal >= 100);
    return next;
  }
}

/// One reveal per session. The rest wait on the shelf.
class PebbleSession {
  const PebbleSession._();

  static final pending = <String>[];
  static var presented = false;

  static void offer(Iterable<String> ids) {
    for (final id in ids) {
      if (PebbleBook.byId(id) == null || pending.contains(id)) continue;
      pending.add(id);
    }
  }

  static String? take() {
    if (presented || pending.isEmpty) return null;
    presented = true;
    return pending.removeAt(0);
  }

  static void reset() {
    pending.clear();
    presented = false;
  }
}
