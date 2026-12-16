# Reliability

This note lists the failure modes the 2.36.0 pass handles, the code that handles them, and the test that locks the behavior. Numbers below were measured in `flutter test` on a Linux agent with no phone attached. They are not a device cold start and not a Play Store trace.

## Measured on this agent

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues |
| `flutter test` | 278 passed after merging the weekly reflection (259 after the bug-hunt fixes, 247 before that merge, 203 before this pass) |
| 20,000 fast-clock elapsed calculations | 3.5 ms |
| 2,000 outbox merges | 136 ms |
| Empty SQLite open, schema 7 | 48 ms |
| Timer wakeups while a fast is open | 1 per minute (was 60 per minute) |
| Decoded image cache cap | 48 images or 24 MB (Flutter default is about 1,000 images or 100 MB) |
| Meal JPEG long edge | 1,024 px, under 900 KB, encoded off the UI isolate |
| Photos above 12 megapixels | Refused from the JPEG header before a full decode |
| Profile-mode cold start on a device | Not measured. This machine has no `/dev/kvm` and no emulator. |

The first frame is a short “Opening your log.” note. Preferences are read first because they are local and small. The database open, Firebase, and App Check run after that frame. If the database cannot open, the note becomes “Your log needs a moment.” and the error type is logged without the message. If Firebase is not ready, account actions stay signed out. App Check can fail without blocking the rest of the app.

## Startup, links, signing, backup, and body

| Failure | Handling | Test |
| --- | --- | --- |
| Database still opening | First frame shows “Opening your log.” The shell appears when the file is ready | `audit_fixes_test.dart` |
| Database will not open | Humble note, no exception text | `audit_fixes_test.dart` |
| Firebase or App Check not ready | Account stays signed out. App Check failure is logged and does not block the shell | `audit_fixes_test.dart` |
| Unknown deep link | “That page is not here.” The path is logged without the query string. Today is not shown | `audit_fixes_test.dart` |
| Prod release with no keystore | Gradle throws. Staging can still use the debug key | `audit_fixes_test.dart` |
| Android auto backup | `allowBackup` is false. Extraction rules exclude `snapfast.db` and `app_flutter`, where meal photos live | `audit_fixes_test.dart` |
| Onboarding skip | Weight, height, and age are omitted. Targets are not computed from 70 kg, 170 cm, and age 30 | `audit_fixes_test.dart`, `wiring_test.dart` |
| Privacy text behind the app | `docs/privacy.md`, `docs/privacy-policy.md`, and `docs/PRIVACY_POLICY.md` say 2.36.0 and describe the backup rule | `audit_fixes_test.dart` |

## Fast timer

The open fast is a UTC epoch millisecond, plus an optional monotonic sample (time since boot). A kill, a reboot, or a low-memory restart reads that mark before the larger settings blob. The mark is written first, so a crash between the two writes still knows whether a fast is open.

| Failure | Handling | Test |
| --- | --- | --- |
| App kill | UTC start and monotonic sample are restored from `snapfast.fast` | `reliability_pass_test.dart` fast mark |
| Reboot | Elapsed-realtime resets, so the UTC difference is used | `reliability_pass_test.dart` reboot case |
| Time zone change | Elapsed time uses epoch milliseconds, not the local offset | `reliability_pass_test.dart` UTC span |
| Daylight saving | A 24-hour UTC span stays 24 hours. Calendar walks use wall-clock fields, not `Duration(days: 1)` | `reliability_pass_test.dart`, `hardening_test.dart` |
| Clock set forward or back | On the same boot the monotonic sample wins when it disagrees by more than two minutes. The fast is not cleared | `reliability_pass_test.dart` clock cases |
| Low-memory restart | Same boot, so the stored monotonic sample still matches time since boot | `reliability_pass_test.dart` low-memory case |
| Clock set backward with no monotonic sample | Elapsed time stays at zero and the fast stays open | `reliability_pass_test.dart` |

`FastingEngine.elapsedHours` reads this clock. Eating windows still follow the wall clock, so a 16:8 window that opens at noon still opens at noon on a short or long day (`hardening_test.dart`).

## Offline writes

Meals, fasts, water, weight, and settings are written to SQLite or preferences on the phone first. Circle pulses and cheers are also written to a local outbox (`snapfast.outbox`) before the network call. A failed send stays in the queue and counts an attempt. The same id is not applied twice: a newer `updatedUtcMs` replaces an older one, an equal timestamp with the same body is a no-op, and an older write is ignored. The queue is ordered by time, then id.

A corrupt outbox string is dropped and the next enqueue starts clean. A half-written settings blob falls back to defaults, while a valid fast mark still restores the open fast.

| Failure | Handling | Test |
| --- | --- | --- |
| Network fails mid-save | Op remains queued with its body | `reliability_pass_test.dart` flush |
| Retry of the same write | Idempotent merge | `reliability_pass_test.dart` merge |
| Older remote copy | Ignored | `reliability_pass_test.dart` stale op |
| Corrupt queue | Empty queue, no throw | `reliability_pass_test.dart` prefs |
| Corrupt settings JSON | Defaults, fast mark still applied | `hardening_test.dart` |
| Database file is not SQLite | File is moved aside and a new database is opened | `hardening_test.dart` |

## Errors

`FlutterError.onError`, `PlatformDispatcher.onError`, and a zone around `main` log the error type only. The red error screen is replaced with “Something needs a moment.” Route failures use the same note. No stack trace is shown.

Loading, empty, and retry copy for lessons, the plan, circles, and the camera already lives in `SurfaceCopy` and `CameraGate`. Missed days stay on the slate `#6B7785`.

| Failure | Handling | Test |
| --- | --- | --- |
| Widget build throws | Humble full-screen note | `hardening_test.dart` |
| Model returns junk | Estimate marked failed, no throw | `reliability_pass_test.dart` |
| Saved meal item has odd types | Parsed with defaults | `reliability_pass_test.dart` |
| Backup weekday is not a number | Backup is refused so the plan is not silently changed | `phase7_test.dart` |

## Schema

The database is schema 7. Upgrades add columns only when the table exists, create missing tables, and add `idx_fast_end`. A version 1 file and a version 6 file both open, keep their rows, and gain the later columns or the index.

| Failure | Handling | Test |
| --- | --- | --- |
| Upgrade from version 1 | Columns, check-ins, measures, and the index are added. The meal remains | `schema_migration_test.dart` |
| Upgrade from version 6 | Fast end index is added. The fast note remains | `schema_migration_test.dart` |
| Upgrade from version 4 or 5 on a partial file | Index is skipped until `fast_rows` exists | `phase9_test.dart`, `phase13_test.dart` |

## Camera

| Failure | Handling | Test |
| --- | --- | --- |
| Permission denied | “Camera access is off. You can pick a photo instead.” | `reliability_pass_test.dart` |
| Permanently denied | Points at settings, gallery still works | `reliability_pass_test.dart` |
| Permission revoked mid-session | Camera is released and the message offers a retry or a gallery photo | `reliability_pass_test.dart` |
| No camera | Gallery remains available | `reliability_pass_test.dart` |
| Storage full or photo over 12 megapixels | Humble message, no decode of the full bitmap | `reliability_pass_test.dart` |
| Capture throws | “The photo did not save. You can try again or pick a photo.” | `reliability_pass_test.dart` |

## Notifications

Android 12 and later need the exact-alarm permission for an alarm at a precise minute. Turning reminders on asks for that grant. If it is refused, the schedule uses a while-idle alarm so Doze can still deliver it. The manifest keeps `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`, and `MY_PACKAGE_REPLACED`. The notification plugin restores scheduled alarms after reboot and after an update, and the next launch writes the plan from settings again.

| Failure | Handling | Test |
| --- | --- | --- |
| Exact alarm not granted | While-idle schedule | `reliability_pass_test.dart` |
| Exact alarm granted | Exact while-idle schedule | `reliability_pass_test.dart` |
| Boot receiver or package-replaced action missing | Release audit fails | `phase8_test.dart` |

## Accessibility

Icon-only controls that this pass touched have spoken labels: Back, Choose a photo, Take a photo, the torch, Previous, Next, the timer ring, and pebbles. The tab order is Today, Journal, Snap, Progress, Me. Labels do not change layout.

| Surface | Test |
| --- | --- |
| Timer ring and pebble | `hardening_test.dart` |
| Existing screen labels | `a11y_test.dart` |

## What this does not claim

A profile trace on a phone was not run. Scroll jank was not measured with a frame timeline. The outbox covers circle pulses and cheers. Meals, fasts, water, and weight stay on the phone and are not synced to a server in this build. Crash reports stay off until the person turns them on, and a build with no reporting address sends nothing.

## Compared with other fasting apps

People who use Zero, Fastic, Simple, BodyFast, and HealthifyMe often describe the same kinds of trouble in public reviews: an open fast that disappears after the app is killed or the phone restarts, a timer that jumps when the time zone or the clock changes, a meal that vanishes when the network drops mid-save, a crash on a bad response, and a reminder that stops after reboot, an app update, or a night in Doze. This pass answers those complaints in the ways listed above. It does not quote review scores or counts, and it does not claim SnapFast is free of them on every device.
