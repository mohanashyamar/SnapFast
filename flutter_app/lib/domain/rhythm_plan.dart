import 'day.dart';
import 'fasting.dart';
import 'prayer.dart';

/// Preferred eating window and a guilt-free rest day.
class RhythmPlan {
  const RhythmPlan._();

  static int shiftStart(int minute, int deltaHours) {
    final next = (minute + deltaHours * 60) % 1440;
    return next < 0 ? next + 1440 : next;
  }

  static Set<int> toggle(Set<int> days, DateTime day) {
    final key = DayKey.of(day);
    final next = {...days};
    if (!next.remove(key)) next.add(key);
    return next;
  }

  static bool isRest(Set<int> days, DateTime day) => days.contains(DayKey.of(day));

  static Set<DateTime> dates(Set<int> days) => {
        for (final key in days) DateTime(key ~/ 10000, (key ~/ 100) % 100, key % 100),
      };

  static PlannedWindow window(FastingInput input, DateTime now) {
    final status = FastingEngine.status(input, now);
    if (status.fastingOff) {
      final start = DateTime(now.year, now.month, now.day);
      return PlannedWindow(open: true, opens: start, closes: start.add(const Duration(days: 1)), off: true, lowDay: false);
    }
    if (Protocol.of(input.protocolId) == Protocol.fiveTwo) {
      final start = DateTime(now.year, now.month, now.day);
      return PlannedWindow(open: true, opens: start, closes: start.add(const Duration(days: 1)), off: false, lowDay: status.isLowDay);
    }
    final eatMinutes = (24 - FastingEngine.fastHours(input)) * 60;
    var start = DateTime(now.year, now.month, now.day).add(Duration(minutes: input.eatingStartMinute));
    if (start.isAfter(now)) start = start.subtract(const Duration(days: 1));
    final end = start.add(Duration(minutes: eatMinutes));
    if (now.isBefore(end)) {
      return PlannedWindow(open: true, opens: start, closes: end, off: false, lowDay: false);
    }
    final next = start.add(const Duration(days: 1));
    return PlannedWindow(open: false, opens: next, closes: next.add(Duration(minutes: eatMinutes)), off: false, lowDay: false);
  }

  static FaithSpan faithSpan(DateTime now, SunTimes today, SunTimes tomorrow) {
    if (now.isBefore(today.suhoorEnds)) {
      return FaithSpan(open: true, opens: today.iftar.subtract(const Duration(days: 1)), closes: today.suhoorEnds);
    }
    if (now.isBefore(today.iftar)) {
      return FaithSpan(open: false, opens: today.iftar, closes: tomorrow.suhoorEnds);
    }
    return FaithSpan(open: true, opens: today.iftar, closes: tomorrow.suhoorEnds);
  }

  static String preview({
    required FastingInput input,
    required DateTime now,
    required bool restDay,
    required bool gentle,
    required bool faith,
    SunTimes? todaySun,
    SunTimes? tomorrowSun,
  }) {
    if (input.activeFastStartMs > 0 && !input.pregnant) {
      return _running(input: input, gentle: gentle, faith: faith, sentence: true);
    }
    if (faith && todaySun != null && tomorrowSun != null) {
      final span = faithSpan(now, todaySun, tomorrowSun);
      if (restDay) return 'A pause today. The next window still follows suhoor and iftar.';
      if (span.open) return 'The eating window is open, from iftar toward suhoor.';
      return 'The fast runs from suhoor to iftar. The window opens at iftar.';
    }
    final planned = window(input, now);
    if (gentle) {
      if (planned.off) return restDay ? 'Rest day. Fasting targets are off.' : 'Fasting targets are off.';
      if (restDay) return 'Rest day. Nothing is owed, and the next window can wait.';
      if (planned.lowDay) return 'A gentler day. The window stays open.';
      return planned.open ? 'The eating window is open.' : 'The next eating window is on its way.';
    }
    if (planned.off) {
      return restDay ? 'Rest day. Fasting targets are off.' : 'Fasting targets are off. Meals can land any time.';
    }
    final open = _hm(planned.opens);
    final close = _hm(planned.closes);
    if (restDay) {
      return planned.open ? 'Rest day. The window is open until $close.' : 'Rest day. Next window opens at $open.';
    }
    if (planned.lowDay) return 'A low day. The window stays open through $close.';
    return planned.open ? 'Eating until $close.' : 'Next window opens at $open.';
  }

  /// A short line under the timer. Gentle and faith stay free of clock digits.
  static String endsLine({required FastingInput input, required DateTime now, required bool gentle, required bool faith}) {
    if (input.activeFastStartMs > 0 && !input.pregnant) {
      return _running(input: input, gentle: gentle, faith: faith, sentence: false);
    }
    final planned = window(input, now);
    if (gentle || faith) {
      if (planned.off) return 'The day is open.';
      return planned.open ? 'The window is open.' : 'The next window is on its way.';
    }
    if (planned.off) return 'Meals can land any time.';
    if (planned.open) return 'Ends at ${_hm(planned.closes)}';
    return 'Opens at ${_hm(planned.opens)}';
  }

  static String restLabel({required bool on, required bool gentle, required bool faith}) {
    if (faith) return on ? 'Pause is on' : 'Pause today';
    if (gentle) return on ? 'Resting' : 'Rest today';
    return on ? 'Rest day on' : 'Rest today';
  }

  /// A running fast is the status. Gentle and faith stay free of clock digits.
  static String _running({required FastingInput input, required bool gentle, required bool faith, required bool sentence}) {
    if (gentle || faith) return 'The fast is running.';
    final start = DateTime.fromMillisecondsSinceEpoch(input.activeFastStartMs);
    final end = start.add(Duration(hours: FastingEngine.manualTargetHours(input)));
    final clock = _hm(end);
    return sentence ? 'Fasting until $clock.' : 'Fasting until $clock';
  }

  static String _hm(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class PlannedWindow {
  const PlannedWindow({required this.open, required this.opens, required this.closes, required this.off, required this.lowDay});

  final bool open;
  final DateTime opens;
  final DateTime closes;
  final bool off;
  final bool lowDay;
}

class FaithSpan {
  const FaithSpan({required this.open, required this.opens, required this.closes});

  final bool open;
  final DateTime opens;
  final DateTime closes;
}
