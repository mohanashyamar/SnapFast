import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:snapfast/domain/day.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/prayer.dart';
import 'package:snapfast/domain/presets.dart';
import 'package:snapfast/domain/rhythm_plan.dart';
import 'package:snapfast/domain/starter_program.dart';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test("tomorrow's weekday preset is the next civil day", () {
    final ny = tz.getLocation('America/New_York');
    final now = tz.TZDateTime(ny, 2026, 11, 1, 0, 30);
    expect(now.weekday, DateTime.sunday);
    expect(now.add(const Duration(days: 1)).weekday, DateTime.sunday);
    expect(DayKey.shift(now, 1).weekday, DateTime.monday);

    var raw = PresetBook.addSaved('', fastHours: 16, eatStartMinute: 0);
    raw = PresetBook.addSaved(raw, fastHours: 14, eatStartMinute: 10 * 60);
    var plan = PresetBook.writeDay('', DateTime.sunday, 's1');
    plan = PresetBook.writeDay(plan, DateTime.monday, 's2');
    final window = ReminderWindow.resolve(
      weekPlanOn: true,
      weekPlan: plan,
      savedPresets: raw,
      eatingStartMinute: 0,
      fastHours: 16,
      now: now,
    );
    final opened = !DateTime(now.year, now.month, now.day).isAfter(now);
    if (opened) {
      expect(window.fastHours, 14);
      expect(window.eatStart, 10 * 60);
    }
  });

  test('the sixth saved preset does not reuse s5', () {
    var raw = '';
    for (var i = 0; i < 6; i++) {
      raw = PresetBook.addSaved(raw, fastHours: 16, eatStartMinute: i * 30);
    }
    final saved = PresetBook.saved(raw);
    expect(saved, hasLength(4));
    expect(saved.map((preset) => preset.id).toSet(), hasLength(4));
    expect(saved.last.id, 's6');
    expect(PresetBook.byId(raw, 's6', fallback: FastPreset.builtIn.first).eatStartMinute, 5 * 30);
    expect(PresetBook.byId(raw, 's5', fallback: FastPreset.builtIn.first).id, 's5');
  });

  test('city offsets follow real daylight-saving rules', () {
    expect(PrayerCalc.zoneOffsetMinutes('Europe/London', DateTime(2026, 10, 1)), 60);
    expect(PrayerCalc.zoneOffsetMinutes('Europe/London', DateTime(2026, 10, 26)), 0);
    expect(PrayerCalc.zoneOffsetMinutes('Europe/Berlin', DateTime(2026, 10, 1)), 120);
    expect(PrayerCalc.zoneOffsetMinutes('Europe/Paris', DateTime(2026, 10, 26)), 60);
    expect(PrayerCalc.zoneOffsetMinutes('Europe/Madrid', DateTime(2026, 10, 1)), 120);
    expect(PrayerCalc.zoneOffsetMinutes('America/New_York', DateTime(2026, 3, 7)), -300);
    expect(PrayerCalc.zoneOffsetMinutes('America/New_York', DateTime(2026, 3, 9)), -240);
    expect(PrayerCalc.zoneOffsetMinutes('America/Toronto', DateTime(2026, 3, 9)), -240);
    expect(PrayerCalc.zoneOffsetMinutes('America/Mexico_City', DateTime(2026, 1, 15)), -360);
    expect(PrayerCalc.zoneOffsetMinutes('America/Mexico_City', DateTime(2026, 7, 15)), -360);
  });

  test('the 14-day plan keeps the civil day across spring-forward', () {
    final ny = tz.getLocation('America/New_York');
    final start = tz.TZDateTime(ny, 2026, 3, 1);
    final now = tz.TZDateTime(ny, 2026, 3, 9);
    expect(now.difference(start).inDays, 7);
    expect(StarterProgram.dayIndex(start: start, now: now, paused: false, holdDay: 0), 8);
    final restarted = DayKey.shift(DateTime(now.year, now.month, now.day), -8);
    expect(restarted, DateTime(2026, 3, 1));
    expect(now.subtract(const Duration(days: 8)).day, isNot(1));
    final painted = DayKey.shift(DateTime(start.year, start.month, start.day), 8);
    expect(DateTime(painted.year, painted.month, painted.day), DateTime(2026, 3, 9));
  });

  test('the rhythm window and yesterday iftar use civil days', () {
    final ny = tz.getLocation('America/New_York');
    final now = tz.TZDateTime(ny, 2026, 11, 1, 22);
    final planned = RhythmPlan.window(const FastingInput(protocolId: '16:8', eatingStartMinute: 60), now);
    expect(planned.open, isFalse);
    expect(planned.opens.day, 2);
    expect(planned.opens.hour, 1);

    final iftar = tz.TZDateTime(ny, 2026, 11, 1, 17, 30);
    expect(iftar.subtract(const Duration(days: 1)).hour, isNot(17));
    final span = RhythmPlan.faithSpan(
      tz.TZDateTime(ny, 2026, 11, 1, 0, 30),
      SunTimes(suhoorEnds: tz.TZDateTime(ny, 2026, 11, 1, 5), iftar: iftar),
      SunTimes(suhoorEnds: tz.TZDateTime(ny, 2026, 11, 2, 5), iftar: tz.TZDateTime(ny, 2026, 11, 2, 17, 30)),
    );
    expect(span.opens.day, 31);
    expect(span.opens.hour, 17);
    expect(span.opens.minute, 30);
  });
}
