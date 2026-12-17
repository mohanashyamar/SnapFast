import 'package:timezone/timezone.dart' as tz;

import '../domain/day.dart';
import '../domain/widget_board.dart';

/// Local notification copy and schedule. Channel id matches the Kotlin app.
class PlannedNotice {
  const PlannedNotice({required this.id, required this.title, required this.body, required this.when});

  final int id;
  final String title;
  final String body;
  final DateTime when;
}

class ReminderPlanner {
  const ReminderPlanner._();

  static const channelId = 'fasting';
  static const channelName = 'Fasting reminders';
  static const windowOpen = 11;
  static const windowClose = 12;
  static const fastTarget = 13;
  static const suhoor = 15;
  static const iftar = 16;
  static const testId = 17;
  static const weeklyNote = 18;
  static const hydrationBase = 20;

  static const testTitle = 'SnapFast';
  static const testBody = 'SnapFast can reach you. This is a test.';

  static List<PlannedNotice> plan({
    required DateTime now,
    required bool remindersOn,
    required int eatingStartMinute,
    required int fastHours,
    required int activeFastStartMs,
    required int targetHours,
    required bool hydration,
    required bool ramadan,
    DateTime? suhoorAt,
    DateTime? iftarAt,
    bool quietHours = false,
    int quietStartMinute = 22 * 60,
    int quietEndMinute = 7 * 60,
    int leadMinutes = 0,
    bool restMode = false,
    bool fastStart = true,
    bool fastEnd = true,
    bool weekly = false,
  }) {
    if (!remindersOn || restMode) return const [];
    final eat = fastHours.clamp(0, 23);
    final window = (24 - eat) * 60;
    final lead = leadMinutes.clamp(0, 180);
    final open = _next(now, (eatingStartMinute - lead + 1440) % 1440);
    final close = _next(now, (eatingStartMinute + window - lead + 1440) % 1440);
    final openBody = lead > 0
        ? 'The eating window opens soon. A meal is there if you want it.'
        : 'Your eating window is open. A meal photo is there if you want it.';
    final closeBody = lead > 0
        ? 'The eating window closes soon. The fast can continue quietly.'
        : 'The eating window has closed. The fast can continue quietly.';
    final items = <PlannedNotice>[
      if (fastEnd) PlannedNotice(id: windowOpen, title: 'SnapFast', body: openBody, when: open),
      if (fastStart) PlannedNotice(id: windowClose, title: 'SnapFast', body: closeBody, when: close),
    ];
    if (fastEnd && activeFastStartMs > 0 && targetHours > 0) {
      final reached = DateTime.fromMillisecondsSinceEpoch(activeFastStartMs).add(Duration(hours: targetHours));
      if (reached.isAfter(now)) {
        items.add(PlannedNotice(
          id: fastTarget,
          title: 'SnapFast',
          body: 'The fast reached its planned length. Ending it is optional.',
          when: reached,
        ));
      }
    }
    if (hydration && !ramadan) {
      for (var i = 0; i < 3; i++) {
        final hour = 10 + i * 4;
        items.add(PlannedNotice(
          id: hydrationBase + i,
          title: 'SnapFast',
          body: 'A sip of water is available if you want one.',
          when: _next(now, hour * 60),
        ));
      }
    }
    if (ramadan && suhoorAt != null && iftarAt != null) {
      items.add(PlannedNotice(
        id: suhoor,
        title: 'SnapFast',
        body: 'Suhoor time is near. Water and a meal are there if you want them.',
        when: _ahead(now, suhoorAt),
      ));
      items.add(PlannedNotice(
        id: iftar,
        title: 'SnapFast',
        body: 'Iftar time is near. Dates and water are a gentle way to open.',
        when: _ahead(now, iftarAt),
      ));
    }
    if (weekly) {
      var when = nextWeekly(now);
      if (quietHours && inQuiet(when, quietStartMinute, quietEndMinute)) {
        when = afterQuiet(when, quietEndMinute);
      }
      items.add(PlannedNotice(id: weeklyNote, title: 'SnapFast', body: WidgetBoard.weeklyNotice, when: when));
    }
    if (!quietHours) return items;
    return [
      for (final item in items)
        if (item.id == suhoor || item.id == iftar || !inQuiet(item.when, quietStartMinute, quietEndMinute)) item,
    ];
  }

  /// Next Sunday at 17:00, or later the same Sunday when that hour is still ahead.
  static DateTime nextWeekly(DateTime now) {
    final days = (DateTime.sunday - now.weekday) % 7;
    var at = _onClock(now, now.year, now.month, now.day + days, 17, 0);
    if (!at.isAfter(now)) at = _calendarDaysAfter(at, 7);
    return at;
  }

  /// First quiet-end after [when]. Used so a chosen weekly note still arrives.
  static DateTime afterQuiet(DateTime when, int endMinute) {
    final end = endMinute % 1440;
    var at = _onClock(when, when.year, when.month, when.day, end ~/ 60, end % 60);
    if (!at.isAfter(when)) at = _calendarDaysAfter(at, 1);
    return at;
  }

  /// True when [when] falls inside a window that may wrap past midnight.
  static bool inQuiet(DateTime when, int startMinute, int endMinute) {
    final start = startMinute % 1440;
    final end = endMinute % 1440;
    if (start == end) return false;
    final minute = when.hour * 60 + when.minute;
    if (start < end) return minute >= start && minute < end;
    return minute >= start || minute < end;
  }

  static DateTime _next(DateTime now, int minuteOfDay) {
    final minute = minuteOfDay % 1440;
    var at = _onClock(now, now.year, now.month, now.day, minute ~/ 60, minute % 60);
    if (!at.isAfter(now)) at = _calendarDaysAfter(at, 1);
    return at;
  }

  static DateTime _ahead(DateTime now, DateTime at) {
    if (at.isAfter(now)) return at;
    return _calendarDaysAfter(at, 1);
  }

  /// Wall time in the same zone as [basis]. A [tz.TZDateTime] keeps its location,
  /// so autumn fall-back and spring-forward follow that zone's rules.
  /// A plain [DateTime] uses [DayKey.atMinute], the civil wall clock.
  static DateTime _onClock(DateTime basis, int year, int month, int day, int hour, int minute) {
    if (basis is tz.TZDateTime) {
      return tz.TZDateTime(basis.location, year, month, day, hour, minute);
    }
    return DayKey.atMinute(DateTime(year, month, day), hour * 60 + minute);
  }

  /// The same clock time [days] calendar days later. Not 24 hours times [days]:
  /// on the autumn fall-back, 24 hours after 00:30 is 23:30 the same night.
  /// Plain values go through [DayKey.shift]. A zoned value stays in that location.
  static DateTime _calendarDaysAfter(DateTime at, int days) {
    if (at is tz.TZDateTime) {
      return tz.TZDateTime(
        at.location,
        at.year,
        at.month,
        at.day + days,
        at.hour,
        at.minute,
        at.second,
        at.millisecond,
        at.microsecond,
      );
    }
    return DayKey.shift(at, days);
  }
}
