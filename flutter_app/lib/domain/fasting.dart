import 'day.dart';
import 'fast_clock.dart';

class Protocol {
  const Protocol(this.id, this.label, this.fastHours);
  final String id;
  final String label;
  final int fastHours;

  static const p12 = Protocol('12:12', '12:12', 12);
  static const p14 = Protocol('14:10', '14:10', 14);
  static const p16 = Protocol('16:8', '16:8', 16);
  static const p18 = Protocol('18:6', '18:6', 18);
  static const omad = Protocol('OMAD', 'OMAD', 23);
  static const fiveTwo = Protocol('5:2', '5:2', 0);
  static const custom = Protocol('custom', 'Custom', -1);
  static const all = [p12, p14, p16, p18, omad, fiveTwo, custom];

  static Protocol of(String id) =>
      all.firstWhere((p) => p.id == id, orElse: () => p16);
}

class FastingInput {
  const FastingInput({
    this.protocolId = '16:8',
    this.customFastHours = 14,
    this.eatingStartMinute = 12 * 60,
    this.calorieTarget = 2000,
    this.lowDayCalories = 500,
    this.lowDays = const {1, 4},
    this.activeFastStartMs = 0,
    this.gentleSupport = false,
    this.pregnant = false,
  });

  final String protocolId;
  final int customFastHours;
  final int eatingStartMinute;
  final int calorieTarget;
  final int lowDayCalories;
  final Set<int> lowDays;
  final int activeFastStartMs;
  final bool gentleSupport;
  final bool pregnant;

  @override
  bool operator ==(Object other) {
    return other is FastingInput &&
        protocolId == other.protocolId &&
        customFastHours == other.customFastHours &&
        eatingStartMinute == other.eatingStartMinute &&
        calorieTarget == other.calorieTarget &&
        lowDayCalories == other.lowDayCalories &&
        activeFastStartMs == other.activeFastStartMs &&
        gentleSupport == other.gentleSupport &&
        pregnant == other.pregnant &&
        _sameInts(lowDays, other.lowDays);
  }

  @override
  int get hashCode => Object.hash(
    protocolId,
    customFastHours,
    eatingStartMinute,
    calorieTarget,
    lowDayCalories,
    activeFastStartMs,
    gentleSupport,
    pregnant,
    Object.hashAllUnordered(lowDays),
  );
}

bool _sameInts(Set<int> a, Set<int> b) =>
    identical(a, b) || (a.length == b.length && a.containsAll(b));

class FastingStatus {
  const FastingStatus({
    required this.inEatingWindow,
    required this.nextChange,
    required this.progress,
    required this.isLowDay,
    required this.calorieTarget,
    required this.manualFast,
    required this.fastStartedAt,
    required this.targetHours,
    this.fastingOff = false,
  });

  final bool inEatingWindow;
  final DateTime? nextChange;
  final double progress;
  final bool isLowDay;
  final int calorieTarget;
  final bool manualFast;
  final DateTime? fastStartedAt;
  final int targetHours;
  final bool fastingOff;
}

enum Stage { fed, early, fatBurn, ketosis, autophagy }

extension StageLabel on Stage {
  String get label => switch (this) {
    Stage.fed => 'Starting out',
    Stage.early => 'Settling in',
    Stage.fatBurn => 'Steady',
    Stage.ketosis => 'Deep in your fast',
    Stage.autophagy => 'A long stretch',
  };

  /// A short mark for the shoreline, where the full name would wrap.
  String get mark => switch (this) {
    Stage.fed => 'Start',
    Stage.early => 'Settling',
    Stage.fatBurn => 'Steady',
    Stage.ketosis => 'Deep',
    Stage.autophagy => 'Long',
  };

  int get fromHours => switch (this) {
    Stage.fed => 0,
    Stage.early => 4,
    Stage.fatBurn => 12,
    Stage.ketosis => 18,
    Stage.autophagy => 24,
  };
}

class MealStamp {
  const MealStamp({
    required this.timestampMs,
    required this.calories,
    required this.withinWindow,
  });
  final int timestampMs;
  final int calories;
  final bool withinWindow;
}

enum DayMark { good, pause, miss, empty, upcoming }

class FastingEngine {
  const FastingEngine._();

  static const gentleCapHours = 14;
  static const stageNote =
      'These names mark time on the clock. They do not describe a change in the body. Hours are approximate and vary by person. This is not medical advice.';

  static int fastHours(FastingInput s) {
    final p = Protocol.of(s.protocolId);
    final raw = p == Protocol.custom
        ? s.customFastHours.clamp(12, 23)
        : p.fastHours;
    return _cap(raw, s.gentleSupport);
  }

  static int manualTargetHours(FastingInput s) {
    final h = fastHours(s);
    return _cap(h > 0 ? h : 16, s.gentleSupport);
  }

  static int _cap(int hours, bool on) =>
      on && hours > gentleCapHours ? gentleCapHours : hours;

  static bool protocolAllowed(Protocol p, {required bool gentleSupport}) {
    if (!gentleSupport) return true;
    if (p == Protocol.fiveTwo || p == Protocol.p18 || p == Protocol.omad) {
      return false;
    }
    return true;
  }

  static FastingStatus status(FastingInput s, [DateTime? now]) {
    final n = now ?? DateTime.now();
    if (s.pregnant) {
      return FastingStatus(
        inEatingWindow: true,
        nextChange: null,
        progress: 0,
        isLowDay: false,
        calorieTarget: s.calorieTarget,
        manualFast: false,
        fastStartedAt: null,
        targetHours: 0,
        fastingOff: true,
      );
    }
    final protocol = Protocol.of(s.protocolId);
    if (s.activeFastStartMs > 0) {
      final start = DateTime.fromMillisecondsSinceEpoch(s.activeFastStartMs);
      final targetH = manualTargetHours(s);
      final target = start.add(Duration(hours: targetH));
      final low = protocol == Protocol.fiveTwo && s.lowDays.contains(n.weekday);
      final minutes = n.difference(start).inMinutes;
      return FastingStatus(
        inEatingWindow: false,
        nextChange: target,
        progress: minutes / (targetH * 60),
        isLowDay: low,
        calorieTarget: low ? s.lowDayCalories : s.calorieTarget,
        manualFast: true,
        fastStartedAt: start,
        targetHours: targetH,
      );
    }
    if (protocol == Protocol.fiveTwo) {
      final low = s.lowDays.contains(n.weekday);
      final dayStart = DayKey.date(n);
      final frac = n.difference(dayStart).inMinutes / 1440;
      return FastingStatus(
        inEatingWindow: true,
        nextChange: DayKey.shift(dayStart, 1),
        progress: frac,
        isLowDay: low,
        calorieTarget: low ? s.lowDayCalories : s.calorieTarget,
        manualFast: false,
        fastStartedAt: null,
        targetHours: 0,
      );
    }
    final hours = fastHours(s);
    final window = eatingWindow(s, n);
    final eatMinutes = (24 - hours) * 60;
    if (n.isBefore(window.end)) {
      return FastingStatus(
        inEatingWindow: true,
        nextChange: window.end,
        progress: eatMinutes == 0 ? 0 : n.difference(window.start).inMinutes / eatMinutes,
        isLowDay: false,
        calorieTarget: s.calorieTarget,
        manualFast: false,
        fastStartedAt: null,
        targetHours: hours,
      );
    }
    final nextStart = window.nextStart;
    final fastMin = nextStart.difference(window.end).inMinutes;
    return FastingStatus(
      inEatingWindow: false,
      nextChange: nextStart,
        progress: fastMin == 0 ? 0 : n.difference(window.end).inMinutes / fastMin,
      isLowDay: false,
      calorieTarget: s.calorieTarget,
      manualFast: false,
      fastStartedAt: null,
      targetHours: hours,
    );
  }

  /// Eating window anchored to the chosen wall clock, not a 24-hour step.
  static ({DateTime start, DateTime end, DateTime nextStart}) eatingWindow(FastingInput s, DateTime n) {
    final eatMinutes = (24 - fastHours(s)) * 60;
    var start = DayKey.atMinute(n, s.eatingStartMinute);
    if (start.isAfter(n)) start = DayKey.shift(start, -1);
    final end = DayKey.addMinutes(start, eatMinutes);
    return (start: start, end: end, nextStart: DayKey.shift(start, 1));
  }

  static double elapsedHours(FastingStatus st, DateTime now) {
    if (st.fastingOff) return 0;
    if (st.manualFast && st.fastStartedAt != null) {
      final startUtc = st.fastStartedAt!.toUtc().millisecondsSinceEpoch;
      final elapsed = FastClock.elapsed(
        startUtcMs: startUtc,
        nowUtcMs: now.toUtc().millisecondsSinceEpoch,
        elapsedAtStart: FastClock.elapsedAtStartFor(startUtc),
        elapsedNow: FastClock.elapsedNow(),
      );
      return elapsed.inMilliseconds / 3600000;
    }
    if (!st.inEatingWindow) return st.progress * st.targetHours;
    return 0;
  }

  static Stage? nextStage(double hours) {
    for (final stage in Stage.values) {
      if (stage.fromHours > hours + 0.01) return stage;
    }
    return null;
  }

  static String stageNoteFor(Stage stage) => switch (stage) {
    Stage.fed => 'The first hours. The clock has just started.',
    Stage.early => 'A few hours in. The fast is underway.',
    Stage.fatBurn => 'People often describe this stretch as the middle of a fast. The hours are approximate.',
    Stage.ketosis =>
      'Further along. This name marks time, not a change in the body.',
    Stage.autophagy => 'A day or more on the clock. People differ. This is not a claim about the body.',
  };

  static Stage stageAt(double hours) {
    if (hours >= 24) return Stage.autophagy;
    if (hours >= 18) return Stage.ketosis;
    if (hours >= 12) return Stage.fatBurn;
    if (hours >= 4) return Stage.early;
    return Stage.fed;
  }

  static int dayTarget(FastingInput s, DateTime day) {
    final noon = DateTime(day.year, day.month, day.day, 12);
    return status(s, noon).calorieTarget;
  }

  /// Monday-start week that Today and Progress share.
  static List<DateTime> calendarWeek(DateTime clock) {
    final today = DateTime(clock.year, clock.month, clock.day);
    final start = DayKey.shift(today, 1 - clock.weekday);
    return [for (var i = 0; i < 7; i++) DayKey.shift(start, i)];
  }

  /// Empty days and rest days pause the streak. They do not add a day and they
  /// do not wipe it. A logged day that misses the window, or (when numbers are
  /// shown) goes over the calorie target, stops the count. Rest is only a day
  /// the user marked. A later day in the week is upcoming, not a rest.
  static DayMark markDay({
    required DateTime day,
    required List<MealStamp> meals,
    required FastingInput settings,
    required bool hideCalorieMiss,
    Set<DateTime> restDays = const {},
    Set<int> repairedDays = const {},
    DateTime? now,
  }) {
    final date = DateTime(day.year, day.month, day.day);
    final today = now ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    if (date.isAfter(todayDate)) return DayMark.upcoming;
    final ymd = date.year * 10000 + date.month * 100 + date.day;
    if (repairedDays.contains(ymd)) return DayMark.good;
    if (restDays.any(
      (d) => d.year == date.year && d.month == date.month && d.day == date.day,
    )) {
      return DayMark.pause;
    }
    final dayMeals = meals.where((m) {
      final t = DateTime.fromMillisecondsSinceEpoch(m.timestampMs);
      return t.year == date.year && t.month == date.month && t.day == date.day;
    }).toList();
    if (dayMeals.isEmpty) return DayMark.empty;
    if (dayMeals.any((m) => !m.withinWindow)) return DayMark.miss;
    if (!hideCalorieMiss) {
      final kcal = dayMeals.fold<int>(0, (a, m) => a + m.calories);
      if (kcal > dayTarget(settings, date)) return DayMark.miss;
    }
    return DayMark.good;
  }

  static int streak({
    required List<MealStamp> meals,
    required FastingInput settings,
    required bool hideCalorieMiss,
    DateTime? today,
    Set<DateTime> restDays = const {},
    Set<int> repairedDays = const {},
  }) {
    final now = today ?? DateTime.now();
    var day = DayKey.date(now);
    final hasToday = meals.any((m) {
      final t = DateTime.fromMillisecondsSinceEpoch(m.timestampMs);
      return t.year == day.year && t.month == day.month && t.day == day.day;
    });
    if (!hasToday) day = DayKey.shift(day, -1);
    var count = 0;
    for (var i = 0; i < 60; i++) {
      final mark = markDay(
        day: day,
        meals: meals,
        settings: settings,
        hideCalorieMiss: hideCalorieMiss,
        restDays: restDays,
        repairedDays: repairedDays,
        now: now,
      );
      if (mark == DayMark.miss) break;
      if (mark == DayMark.good) count++;
      day = DayKey.shift(day, -1);
    }
    return count;
  }

  static String clock(Duration d) {
    final m = d.isNegative ? 0 : d.inMinutes;
    final h = m ~/ 60;
    final min = m % 60;
    return '$h:${min.toString().padLeft(2, '0')}';
  }
}
