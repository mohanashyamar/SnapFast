# SnapFast bug report

Confirmed defects in the Flutter app at `v1.3-wip`, version `2.31.0+69`. The product audit in `flutter_app/docs/product-audit.md` is a gap list. Nothing in that list is repeated here.

Daylight-saving cases were run with the process timezone set to `America/New_York` (spring-forward 8 March 2026, fall-back 1 November 2026). There is no Android emulator on this machine, so screens were not tapped at 1.3× and 2× text scale on a 360 dp device. Existing widget tests already cover some 320 dp and 2× layouts. `flutter analyze` and `flutter test` are the checks for this change.

A 24-hour `Duration` is not a civil day when the local clock jumps. `DayKey.shift` moves the calendar date and keeps the clock. Call sites that still add `Duration(days: …)` are listed under the stream that owns the file.

## Fixed here

| Severity | Area | Repro | Status | Test |
| --- | --- | --- | --- | --- |
| High | Progress totals | In `America/New_York`, a meal at noon on 8 March 2026 is missing from the 5-day total that ends 10 March. The column list is March 5, 6, 7, 9, 10. | Fixed in `lib/domain/day.dart` (`DayKey.sum` / `latest`) | `chart columns keep the civil day that holds the meal across spring-forward` |
| High | Steady days | One kept meal on 1 November 2026, counted through 2 November, returns 2. The fall-back day is visited twice and the last day can be skipped. | Fixed in `lib/domain/steady_days.dart` | `a kept day is not counted twice when the week crosses the fall-back` |
| High | Ramadan date | 20 March 2026 at 01:30 in `Asia/Kolkata` is Hijri day 30. 18:00 the same civil day is Hijri day 1. `Hijri` used the UTC instant, so every morning east of UTC was yesterday. | Fixed in `lib/domain/prayer.dart` (`Hijri._jd`) | `a civil morning in India keeps the same Hijri day as that afternoon` |
| High | Suhoor and iftar | On a phone set to `America/New_York`, Dubai on 1 November 2026 shows suhoor at 04:xx instead of 05:xx. The city offset was added as a duration from local midnight, and that duration crosses the fall-back. | Fixed in `lib/domain/prayer.dart` (`PrayerCalc._at`) | `suhoor keeps the city wall clock on a daylight-saving morning` |
| Medium | Challenges | A 7-day water challenge started 8 March 2026 still contains 15 March. The exclusive end landed at 01:00, so the next midnight counted. | Fixed in `lib/domain/challenges.dart` (`inRange`) | `a 7-day challenge ends on the seventh civil day across spring-forward` |
| Medium | Pebbles | The same 7-day challenge, started 1 November 2026, is “done” at 23:00 on 6 November. The last civil day is 7 November. | Fixed in `lib/domain/pebbles.dart` (`stretchDone`) | `a stretch finishes on its last civil day across the fall-back` |
| Medium | Rhythm | A kept meal on 8 March 2026 does not add to the lifetime count when today is 10 March. The look-back skips that civil day. | Fixed in `lib/domain/rhythm.dart` (`lifetimeGood`) | `a kept day on the spring-forward date still counts toward lifetime days` |
| Medium | Eating window | 16:8 with the window opening at 01:00, read at 22:00 on 1 November 2026, says the next opening is 00:00 on 2 November. A 5:2 day on that date rolls at 23:00 the same evening. | Fixed in `lib/domain/fasting.dart` (`status`) | `the next window keeps its clock after the fall-back` |
| Medium | Watch streak | A miss on 2 June 2026 that was repaired, with a kept day on 1 June, leaves the streak at 0. `streak` never received `repairedDays` or rest days, and the watch payload is what calls it. | Fixed in `lib/domain/fasting.dart` and `lib/platform/wear_snapshot.dart` | `a repaired miss stays in the streak` |
| Medium | Fast import | `13/2/2026`, `1/32/2026`, `25:00`, and `08:60` become real fasts because `DateTime` rolls the numbers over. An overnight 20:00 to 01:00 on 1 November ends at 00:00 instead of 01:00. | Fixed in `lib/domain/fast_import.dart` | `an imported clock or slash date that cannot exist is dropped` |
| Low | Weight copy | The error says “66 to 661 lb”. 66 lb is about 29.94 kg and `valid` rejects it. 67 lb is the first whole pound that passes. | Fixed in `lib/domain/body_log.dart` (`invalidCopy`) | `the pound message only names weights the checker accepts` |

`FastingEngine.calendarWeek` and `WeeklyRepair.weekStart` now use `DayKey.shift` as well. The Monday week of 9–15 March 2026 was already seven distinct days, so that case is a guard, not a separate defect.

## Route these

The domain helper is `DayKey.shift`. Suggested fix for every `Duration(days: …)` row: call that instead of adding a 24-hour duration.

| Severity | Area | Repro | Status | Test |
| --- | --- | --- | --- | --- |
| High | Reminders | `ReminderPlanner._next` / `_ahead` (`lib/platform/reminders.dart` lines 116 and 122). At 00:30 on 1 November 2026 in New York, “tomorrow” is 23:30 the same day, so the eating-window or suhoor reminder fires at the wrong clock. | Route to Android widget and notifications | None here. That stream owns scheduling. |
| High | Weekday plan | `ReminderWindow.resolve` (`lib/domain/presets.dart` line 133). After the window has opened at 00:30 on that fall-back Sunday, `add(Duration(days: 1)).weekday` is still Sunday (7), not Monday (1). Tomorrow’s preset is today’s. | Route to onboarding and schedule | None here. |
| High | Prayer offsets | `PrayerCalc._offsetMinutes` (`lib/domain/prayer.dart` lines 188–199). The wall-clock construction above is fixed. The table is still wrong: all of October is standard time in London, Berlin, Paris, and Madrid (BST/CEST runs until the last Sunday); March after the second Sunday is still standard time in New York and Toronto; Mexico City is UTC−6 all year since 2022, and April–October is stored as UTC−5. | Route to onboarding and schedule. Prefer `timezone`’s location offset over the month table. | None for the table. The hour-shift test above only covers construction. |
| High | Starter program | `StarterProgram.dayIndex` (`lib/domain/starter_program.dart` line 14) uses `difference().inDays`. From 1 March to 9 March 2026 in New York that is 7, and the civil span is 8, so the plan is a day behind after the spring-forward. `lib/features/learn_pages.dart` lines 334 and 357 repeat the duration when resuming and when painting each day. | Route to onboarding and schedule | None here. |
| Medium | Saved presets | `PresetBook.capture` (`lib/domain/presets.dart` lines 67–75). The id is `s` plus `saved(raw).length + 1`. After four saves the ids are `s1`–`s4`. The fifth trim keeps `s2`–`s5`. The sixth save is `s5` again. `byId` returns the older row, so a weekday plan of `s5` opens the wrong window. | Route to onboarding and schedule. Number ids from the max existing suffix, not the list length. | None here. |
| Medium | Rhythm plan | `RhythmPlan.window` and `faithSpan` (`lib/domain/rhythm_plan.dart` lines 31, 35, 39, 44, and 50) still add a 24-hour day. The engine’s `status` path is fixed; this copy of the window is not. `lib/features/rhythm_plan_card.dart` line 27 asks for “tomorrow” the same way, so the next suhoor can be computed for today. | Route to onboarding and schedule | None here. |
| Medium | Weekly figures | `WeekDigest` (`lib/domain/week_stats.dart` lines 16–17), `FeelInsight` (`lib/domain/feel_insight.dart` lines 26–27), and `WeekInsight` (`lib/domain/week_insight.dart` lines 21–22). The exclusive end is local midnight plus 24 hours. On 1 November that is 23:00, so the last hour of the transition day is outside the week. | Route to weekly reflection | None here. |
| Medium | Progress marks | `lib/features/progress_screen.dart` lines 130, 171, 346, and 349 build the heat-strip days with `subtract(Duration(days: i))`. The same spring-forward skip as the chart totals, which `DayKey.sum` no longer has. | Route to visual polish | None here. |
| Medium | Journal days | `lib/features/journal_screen.dart` lines 55, 94, 318, and 338. The day chips and the loaded day use `DateTime.now().subtract(Duration(days: i))`. On 10 March the chip two days back shows the 7th, not the 8th. | Route to visual polish | None here. |
| Medium | Today | `lib/features/today_screen.dart` line 235 (yesterday’s pebble), lines 421 and 424 (week stones rebuilt from `weekStart`), and lines 628, 634, and 635 (the repair day). On 9 March, “yesterday” is 7 March, so the free repair and the morning pebble look at the wrong date. | Route to visual polish. `calendarWeek` itself is already on `DayKey.shift`. | None here. |
| Medium | Challenge grid | `lib/features/challenges_page.dart` line 111. `inRange` is fixed. The painted day is still `startDay.add(Duration(days: index))`. On a challenge that starts 1 November, index 1 is 23:00 on 1 November, so two cells are the same civil day. | Route to visual polish | None here. |
| Medium | Progress report | `lib/features/report_page.dart` line 93. The PDF range starts at today minus `Duration(days: days - 1)`, which can begin on the wrong civil day across the spring-forward. | Route to visual polish | None here. |
| Medium | Health Connect pull | `lib/platform/plugins.dart` line 197. `now.subtract(Duration(days: 30))` is 30×24 hours. Across one spring-forward the window starts an hour later than 30 civil days ago, so a record in that hour is not pulled. | Route to Health Connect | None here. |

## Looked for, not confirmed

- Missed days are still slate (`SnapTokens.pause` in `lib/widgets/day_glyph.dart`). No red miss mark turned up.
- Gentle and Faith gates that were read (Today kcal, hydration percent, nutrient card, report draft, home and glance copy) hide digits. No new leak was confirmed.
- Toast timers and the snap paths that were read check `mounted` before `setState`. No dispose crash was confirmed.
- Dark label on the dark card is about 6.4:1. The pause glyph on the light canvas is about 4.1:1, which clears the 3:1 mark for a non-text shape. No contrast bug was confirmed.
- Text at 1.3× and 2× on a 360 dp phone was not run. There is no emulator here.
