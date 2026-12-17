import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:snapfast/platform/health_window.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('a 30-day pull starts at local midnight across a spring-forward', () {
    final ny = tz.getLocation('America/New_York');
    // The day after the 2026 US spring-forward (March 8, 02:00 becomes 03:00).
    final now = tz.TZDateTime(ny, 2026, 3, 9, 15, 30);
    final start = healthReadStart(ny, now, days: 30);

    expect(start.year, 2026);
    expect(start.month, 2);
    expect(start.day, 7);
    expect(start.hour, 0);
    expect(start.minute, 0);
    expect(start.second, 0);
    // February is still standard time. Today's offset is EDT, an hour later.
    expect(now.timeZoneOffset, const Duration(hours: -4));
    expect(start.timeZoneOffset, const Duration(hours: -5));
    expect(start.toUtc(), DateTime.utc(2026, 2, 7, 5));

    // 720 hours before local midnight lands an hour earlier than this civil midnight.
    // That is the spring-forward gap. The read uses the civil midnight instead.
    final byHours = tz.TZDateTime(ny, now.year, now.month, now.day).subtract(const Duration(days: 30));
    expect(start.difference(byHours), const Duration(hours: 1));
  });

  test('a 30-day pull on a zone without a transition is still local midnight', () {
    final utc = tz.UTC;
    final now = tz.TZDateTime.utc(2026, 6, 15, 18, 45);
    final start = healthReadStart(utc, now, days: 30);
    expect(start, tz.TZDateTime.utc(2026, 5, 16));
    expect(start.hour, 0);
  });
}
