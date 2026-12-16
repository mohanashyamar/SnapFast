import '../data/db.dart';
import 'day.dart';
import 'fast_log.dart';

/// One pattern line that joins feel notes with rhythm and hydration.
/// Gentle and faith copy stays free of digits, scores, and streaks.
class FeelInsight {
  const FeelInsight._();

  static const minNoted = 4;
  static const minGroup = 2;
  static const minLift = 0.25;
  static const rhythmSlackMinutes = 90;

  static String line({
    required List<FastRow> fasts,
    required List<WaterRow> water,
    required int waterTarget,
    required bool gentle,
    required bool faith,
    required DateTime clock,
    int windowDays = 28,
  }) {
    final brightWord = faith ? 'At ease' : 'Bright';
    final span = windowDays < 1 ? 1 : windowDays;
    // Civil days, not 24-hour steps. A fall-back day is 25 hours, and the last hour stays inside.
    final midnight = DateTime(clock.year, clock.month, clock.day);
    final start = DayKey.shift(midnight, 1 - span);
    final end = DayKey.shift(midnight, 1);
    bool inside(int ms) => ms >= start.millisecondsSinceEpoch && ms < end.millisecondsSinceEpoch;

    final notedAt = <int, int>{};
    final noted = <int, FastFeel>{};
    final held = <int, bool>{};
    for (final fast in fasts) {
      final endMs = fast.endMs;
      if (endMs == null || !inside(fast.startMs)) continue;
      final feel = FastLog.parseFeel(fast.feel);
      if (feel == null) continue;
      final key = DayKey.fromMs(fast.startMs);
      final previous = notedAt[key];
      if (previous != null && fast.startMs < previous) continue;
      notedAt[key] = fast.startMs;
      noted[key] = feel;
      final minutes = ((endMs - fast.startMs) / 60000).round();
      final target = fast.targetHours * 60;
      held[key] = target > 0 && (minutes - target).abs() <= rhythmSlackMinutes;
    }

    if (noted.isEmpty) return _empty();

    final waterByDay = <int, int>{};
    for (final drop in water) {
      if (!inside(drop.timestamp)) continue;
      final key = DayKey.fromMs(drop.timestamp);
      waterByDay[key] = (waterByDay[key] ?? 0) + drop.ml;
    }

    final days = noted.keys.toList();
    final bright = [for (final day in days) if (noted[day] == FastFeel.bright) day];
    final other = [for (final day in days) if (noted[day] != FastFeel.bright) day];
    if (days.length < minNoted || bright.length < minGroup || other.length < minGroup) {
      return _waiting(brightWord);
    }

    bool hydrated(int day) => waterTarget > 0 && (waterByDay[day] ?? 0) >= waterTarget;
    bool rhythm(int day) => held[day] == true;
    final waterGap = waterTarget <= 0 ? 0.0 : _rate(bright, hydrated) - _rate(other, hydrated);
    final rhythmGap = _rate(bright, rhythm) - _rate(other, rhythm);
    final waterStrong = waterGap >= minLift && bright.where(hydrated).length >= minGroup;
    final rhythmStrong = rhythmGap >= minLift && bright.where(rhythm).length >= minGroup;

    if (waterStrong && rhythmStrong) {
      if ((waterGap - rhythmGap).abs() < 0.05) return _both(gentle: gentle, faith: faith, bright: brightWord);
      return waterGap > rhythmGap ? _water(gentle: gentle, faith: faith, bright: brightWord) : _rhythm(gentle: gentle, faith: faith, bright: brightWord);
    }
    if (waterStrong) return _water(gentle: gentle, faith: faith, bright: brightWord);
    if (rhythmStrong) return _rhythm(gentle: gentle, faith: faith, bright: brightWord);
    return _none();
  }

  static double _rate(List<int> days, bool Function(int day) habit) {
    if (days.isEmpty) return 0;
    return days.where(habit).length / days.length;
  }

  static String _empty() => 'A note on how a fast felt will show a pattern here, when you want one.';

  static String _waiting(String bright) => 'A few more noted days will show whether rhythm or water lines up with $bright.';

  static String _none() => 'No clear pattern yet between these notes and rhythm or water.';

  static String _water({required bool gentle, required bool faith, required String bright}) {
    if (faith) return '$bright days lined up more often with water you kept up.';
    if (gentle) return '$bright days lined up more often with water you kept up.';
    return '$bright days lined up more often with water that reached the goal.';
  }

  static String _rhythm({required bool gentle, required bool faith, required String bright}) {
    if (faith || gentle) return '$bright days lined up more often with a rhythm you kept.';
    return '$bright days lined up more often with a fast that stayed near the plan.';
  }

  static String _both({required bool gentle, required bool faith, required String bright}) {
    if (faith || gentle) return '$bright days lined up with a rhythm you kept and with water you kept up.';
    return '$bright days lined up with a kept rhythm and with water that reached the goal.';
  }
}
