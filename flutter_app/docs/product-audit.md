# SnapFast product audit

Audit of the Flutter app in `flutter_app/` at commit `dec2be8715c6e4b489b733b02c0621b67314aea5` on `v1.3-wip` (version `2.21.0+49`, `flutter_app/pubspec.yaml` line 19 and `flutter_app/lib/config.dart` lines 5–8).

This document is the only change. It does not prescribe copy that shames a missed day, uses red for a pause, shows numbers in Gentle mode, uses religious imagery in Faith mode, or makes a medical claim.

Seven other streams are editing code in parallel: visual polish, weekly reflection, the Android widget, reliability, Circles cheers, the iOS widget and Live Activity, and food-detection accuracy with a veg / non-veg palette. Those streams are named where the current tree already has a start. This audit does not redesign them.

Public competitor notes below are qualitative. Store listings, help pages, and published reviews were read in December 2026. No review was counted, and no figure was invented. Company claims are labeled as claims.

## What SnapFast already is

SnapFast is a local-first fasting log with a cloud meal estimate. Today, Journal, Progress, and Me sit in a shell, with a center Snap action (`flutter_app/lib/features/shell.dart` lines 60–64 and 135–151, `flutter_app/lib/router.dart` lines 47–84).

Already in the tree, and easy to undersell:

- A fast can start and end from Today or the timer, with a short undo (`flutter_app/lib/features/today_screen.dart` lines 559–616).
- Gentle mode hides numbers (`hideNumbers` is `gentle` in `flutter_app/lib/data/settings.dart` line 173). Faith mode hides scores as well (line 174) and is described in onboarding as a plain fast with no points, levels, or imagery (`flutter_app/lib/features/onboarding_screen.dart` line 350).
- Missed and rest days are slate, not red (`flutter_app/lib/widgets/day_glyph.dart` lines 7–15).
- Meal estimates need a one-time agreement (`flutter_app/lib/widgets/ai_consent.dart`). A person can decline and log by hand (`flutter_app/lib/domain/surface_copy.dart` lines 51–54).
- Search covers regional dishes and Open Food Facts. Barcode and a label photo exist (`flutter_app/lib/features/snap_screen.dart`).
- Water, weight, measures, recipes, lessons, a two-week plan, a coach, circles, challenges, pebbles, an encrypted backup, and a phone-made report exist. Me lists them (`flutter_app/lib/features/me_screen.dart` lines 62–184).
- Health Connect / HealthKit, Wear, a home widget, and an iOS Live Activity have bridges. They are scaffolds, not finished daily tools (`flutter_app/lib/platform/health_sync.dart`, `home_bridge.dart`, `live_bridge.dart`).

The positioning note in `docs/POSITIONING.md` promises faith calendars beyond Ramadan, food from where you live, and a “why am I seeing this?” line on every personal card. The Flutter tree keeps Ramadan times and an English dish list. The other two promises are not on screen.

---

## 1. Competitive gap

### Zero

Sources: [App Store listing](https://apps.apple.com/us/app/zero-fasting-food-tracker/id1168348542), [Google Play listing](https://play.google.com/store/apps/details?id=com.zerofasting.zero).

The listing describes a free timer, streaks, weekly trends, articles, a journal of moods, and challenges. Zero Plus is described as adding photo meals, a protein target, water, custom fasts, a fat-burning view, premium articles, and charts that line fasting up with other markers. The Play listing also describes a circadian fast tied to local sunset, fasts up to several days, and a link to Google Fit. The 2026 App Store listing adds a GLP-1 mode for logging doses and side effects.

Public Play reviews complain that a subscription stands in front of the app, that health sync still speaks about Fitbit and Google Fit, and that a paid year could not be paused for pregnancy. App Store review commentary in late 2026 mentions ads that cannot be removed, a GLP-1 question that cannot be dismissed, and billing or cancellation friction.

SnapFast lacks a reading library, a mood graph, sunset-aligned windows, friend challenges at that scale, and sleep or heart-rate charts. It should leave GLP-1 dose and side-effect logging alone. That is medication tracking, and it fights the rule against medical claims. A single calm line is enough: medication questions belong with a doctor, and this app does not record doses.

SnapFast can win on the tone Zero’s reviews are tired of. The fast is usable without a trial wall. Ramadan times stay free (`flutter_app/lib/domain/surface_copy.dart` line 78). There is no ad SDK in the Flutter dependencies. Pregnancy turns fasting targets off (`onboarding_screen.dart` line 352) instead of trapping a subscription.

### Fastic

Sources: [Google Play listing](https://play.google.com/store/apps/details?id=de.fastic.app), [Giga, January 2026](https://www.giga.de/tech/erfahrungen-mit-der-fastic-app-wie-serioes-ist-der-smarte-ernaehrungscoach--01KE73ARVWFR0G1KKDMA0M25TY), [Konsument, December 2025](https://konsument.at/fastic-abofalle-mit-diaet-app-kostenlos-abnehmen/69501).

The Play listing describes macro tracking, a photo scanner, a restaurant-menu scanner, a score across nutrition, activity, hydration, and sleep, an AI chat, a fasting timer, and a live “body status” view.

Public reviews and the two European reports describe a different daily feel: photo portions that run high, a timer graph that sticks, upgrade screens in front of the fast button, and a challenge that readers experienced as a surprise annual charge. Consumer groups have challenged the clarity of the price and the contract.

SnapFast lacks a menu scanner, a lifestyle score, and a chat that is available without Pro (`flutter_app/lib/features/coach_page.dart` locks coach for non-Pro). It should not add a body-status score or a “you failed the challenge, so you pay” loop.

SnapFast can win by keeping the start and end of a fast on buttons that only start and end a fast, and by showing the store’s own price (`surface_copy.dart` lines 63–65).

### Simple

Sources: [Fortune review, April 2026](https://fortune.com/article/simple-app-review/), [Autonomous review, August 2026](https://www.autonomous.ai/ourblog/simple-app-review-for-weight-loss-and-intermittent-fasting). The App Store name in those pieces is Simple’s AI weight-loss coach.

Writers describe a long opening quiz, a plan in the 12- to 16-hour range, photo and voice logging, an AI coach called Avo, a 1-to-4 meal score based on protein, fiber, saturated fat, sodium, and calcium, and sync with Apple Health and Google Fit. Water is logged by hand. The quiz is also where the paid offer appears, and the price is not on the marketing page before the questions.

Complaints in those write-ups and in public App Store comments: food amounts that are vague, logs that disappear, reminders that pile up, and cancellation that is hard to find. Some people miss an exact calorie log after the app moved to scores.

SnapFast already has the kind half of Simple’s idea. Gentle mode hides the figures instead of replacing them with a grade. Voice stays on the device when the recognizer exists (`flutter_app/lib/features/snap_screen.dart` lines 315–323). What is missing is a plan that notices a person’s real week and shifts the window, and a coach note that is available on the free fast.

### BodyFast

Sources: [BodyFast help: Coach benefits](https://help.bodyfast.app/hc/en-001/articles/34674242393746-What-are-the-benefits-of-the-BodyFast-Coach), [App Store listing](https://apps.apple.com/us/app/bodyfast-intermittent-fasting/id1189568780), [Google Play listing](https://play.google.com/store/apps/details?id=com.bodyfast).

The help article lists a free timer, standard plans, progress, water, fasting stages, and a knowledge pool. Coach adds a weekly plan that changes with progress, a large plan library, custom plans, daily coaching, weekly challenges, recipes, a food scanner, a weekly skip day (“Joker Day”), and priority support.

A public App Store review asks for the plan to honor meals that cannot move, such as a work dinner, and asks the app to show evidence for the claim that a changing schedule works better. Play reviews include people who paid and could not finish account setup.

SnapFast has rest mode and a 14-hour cap, which cover part of a skip day. It does not rebuild the week around one immovable meal. That is the gap worth taking. The scientific claim is not worth taking.

### HealthifyMe

Sources: [App Store listing (India)](https://apps.apple.com/in/app/healthify-ai-calorie-tracker/id943712366), [Indian Express, September 2023](https://indianexpress.com/article/technology/artificial-intelligence/healthifyme-snap-ai-calorie-tracking-8951205/).

The listing describes photo and voice calorie logs, an AI coach (Ria) that can draft meal plans, recipes, and grocery lists, plus water, sleep, weight, and workouts. It also describes Auto Snap: the app watches the camera roll and logs food photos without a person opening it. The Indian Express piece says the company claims Indian dishes are a focus, that a smaller on-phone model filters non-food photos, and that only food photos are uploaded. Public comments on Indian fitness forums describe paywall pressure, a crowded screen, and photo guesses that miss mixed dishes and fillings.

SnapFast’s regional file is a thin English list. `flutter_app/assets/regional_dishes.json` stores one `en` name per dish, and many rows are tagged as the closest US or UK database food rather than a weighed Indian portion (idli maps to an FNDDS idli; several curries map to a generic curry). North and South India are two chips (`flutter_app/lib/domain/cuisine.dart` lines 50–66). There is no Hindi or Tamil string.

SnapFast should not copy gallery scanning. A camera roll is a private album, and “fire and forget” logging removes the moment a person checks the guess. The on-phone food filter is the part worth copying, before any byte is uploaded.

### MyFitnessPal

Sources: [Barcode scanner help](https://support.myfitnesspal.com/hc/en-us/articles/360032624771-How-to-use-the-Barcode-Scanner), [Google Play listing](https://play.google.com/store/apps/details?id=com.myfitnesspal.android).

The help article says barcode scan has been a Premium feature since October 2022, then describes a path of plus, barcode, serving, and log. The broader product is a large shared food database, a diary, exercise, recipes, and a web companion. Public reviews over 2025–2026 dwell on that paywall, on ads, on redesigns that added taps, and on foods that are duplicated or wrong. People who cook at home gain less from the database than people who eat packaged food.

SnapFast’s barcode path is in the free snap screen and uses Open Food Facts (`snap_screen.dart` lines 207–219). That is a real opening, with a real limit: Indian packaged foods are uneven in that database, which is why the label scanner matters (`snap_screen.dart` lines 551–565). SnapFast lacks a web diary, an exercise log, and a database a household can correct for everyone else.

### Cal AI

Source: [App Store listing](https://apps.apple.com/us/app/cal-ai-calorie-tracker/id6480417616).

The listing is a short loop: answer lifestyle questions, photograph a meal, read a breakdown. It says analysis requires a subscription, and it says the app is not medical advice. The same listing includes an Apple Watch app. Public reviews praise one photo for a mixed plate and the freedom to overwrite macros. They also describe guesses that are wildly high, scans that never reappear, weak results on food outside a US pattern, and Apple Health calorie burn that does not match the phone.

SnapFast’s confirm step is the right answer to a wild guess. The current save path then throws away the advantage: the photo is shown in the editor and is not written onto the meal row (section 3). A person who hits Cal AI’s “the meal vanished” bug would hit an empty photo shelf here too.

### Where SnapFast can be clearly better

| Market habit | SnapFast’s opening |
| --- | --- |
| Trial walls, surprise annual plans, ads on the fast button | A fast that works before any purchase. The price is the store price. No ads. |
| Streaks, grades, and red miss marks | Slate pauses, Gentle without figures, Faith without points or imagery. |
| Photo guesses with no local food sense | A dish book, a label scan, and a correction sheet. The book needs real portions and local names. |
| Accounts required before the timer | The log stays on the phone. Cloud is a choice: estimate, backup, or a circle signal. |
| Gallery scanning and dose tracking | Leave both out. They spend trust and they slide into medical or surveillance territory. |
| Plans that ignore a fixed family meal | A window that wraps around one meal the person marks as fixed. |

---

## 2. UX audit

### Navigation

Four tabs and a raised camera: Today, Journal, Progress, Me, Snap (`shell.dart` lines 60–64, 135–151). The timer is not a tab. Today links to it with “Open timer” (`today_screen.dart` lines 314–318). Coach, circles, recipes, lessons, the plan, drinks, and the report live under Me (`me_screen.dart` lines 118–166). That is a long settings list for things that are part of the habit.

`GoRouter` sends an onboarded person to `/today` for any path outside the shell, `/timer`, and `/snap` (`router.dart` lines 36–43). A future link for a shared recipe or a circle invite would bounce to Today until that allow-list grows.

### Tap counts

Counts start from Today, already onboarded. System permission dialogs are not counted. Typing is named separately.

| Action | Path | Taps |
| --- | --- | --- |
| Start a fast, schedule already in the fasting phase, no manual fast | Today, **Start fast** (`today_screen.dart` lines 603–616) | 1 |
| Start a fast while the eating window is open | **Open timer**, then **Start fast** (`timer_screen.dart` lines 269–276) | 2 |
| Start a 16-, 18-, or 20-hour fast | **Quick fast** pill (`today_enhancements.dart` lines 43–66). Hidden when Faith, Gentle, the 14-hour cap, or pregnancy is on (lines 25–27) | 1, and it also changes the protocol |
| Log a photo meal, consent already given, photo looks usable | Center **Snap a meal**, shutter (`snap_screen.dart` lines 581–582), **Add** (`meal_editor.dart` lines 332–346) | 3 |
| Same, first estimate ever | The sheet **Agree and continue** (`ai_consent.dart` lines 32–36) sits before analysis | 4 |
| Same, photo-quality warning | **Analyze anyway** is an extra tap (`snap_screen.dart` lines 568–574) | 4 |
| Log a known dish | Snap, **Search** (`snap_screen.dart` line 439), **Search** (line 657), **Log it** (lines 675–682) | 4, plus the query |
| Log a described meal | Snap, **Search**, **Estimate**, **Add** | 4, plus the sentence |
| Correct a name or a portion while the sheet is open | Edit the name field (line 235) or a portion pill (lines 243–251), then **Add** | 2, plus typing |
| Correct a meal already on Today | Tap the row, edit, **Add** (`today_screen.dart` lines 541–550) | 3, plus the edit |

Best-in-class photo apps advertise “one photo, then the breakdown.” Their confirm step is often the same length as SnapFast’s three taps, and their reviews say the guess is where time goes, not the shutter. MyFitnessPal’s own barcode help is a longer chain, and the scanner sits behind Premium.

SnapFast’s three-tap photo with a required **Add** is the right shape, because a wrong plate should be fixed before it is logged. Two things make it feel longer than that count:

- The free scan is spent when the estimate returns, before **Add** (`snap_screen.dart` lines 191–205, `providers.dart` lines 46–51). Closing the sheet still costs a scan. Three free scans a day (`vision.dart` lines 395–401) then feel smaller than they are.
- During the eating window the primary button is **Snap a meal**, so the fast itself is a detour. Gentle and Faith hide the one-tap presets, so those modes always take the timer detour.

Correction is close to best-in-class if the sheet is already open: a name, a portion word, oil as none / little / a lot, and per-item grams. The vision chip **Ready** / **Check this** is not editable (`meal_editor.dart` lines 173–180). There is no “this is the wrong dish, swap it” that keeps the photo attached, because the photo is not stored (section 3).

### Onboarding drop-off

Six steps (`onboarding_screen.dart` lines 187–215): welcome, feel and wake, modes, a required health acknowledgement, body, plan.

- **Just start** jumps to the acknowledgement (lines 219–225). That is the short path.
- The acknowledgement cannot be skipped (lines 86–87 and 371–383). The sentence is appropriate. It is also the first hard stop, and it sits after two optional screens on the long path.
- **Skip** on body jumps to the plan (line 405) and still leaves the fields at their defaults, 70 kg, 170 cm, and age 30 (lines 44–46). Finish writes those defaults into targets (lines 95–128). A person who skipped has still stored a body.
- Gentle hides the protocol controls on the last step (line 412). Someone who chose Gentle never sees the window they are about to keep.
- Sign-in is optional and, without Firebase, says the build has no project (lines 156–159). Good. It should stay off the critical path.
- There is no paywall in onboarding. Keep it that way. Simple and BodyFast put the offer in the quiz, and that is the complaint.

A calmer first run: **Just start**, the acknowledgement, and Today, with body and protocol offered later from Me. Defaults should stay unset when the person skips.

### Screen by screen

| Screen | What works | Friction and missing states |
| --- | --- | --- |
| Today | One primary button, empty meals copy, undo on start and end, Ramadan as a text chip (`ramadan_chip.dart`) | No offline banner. Rest mode hides the primary button (`today_screen.dart` line 560) with no replacement action on that slot. Quick fast is absent in Gentle and Faith. |
| Journal | Day picker, meals / photos / reflection, empty copy | The photo shelf depends on `photoPath` (`journal_screen.dart` line 225), which new snaps do not set. The weekly reflection card is inside a day segment (`journal_screen.dart` lines 802–844) and says “This week” without showing earlier weeks back. No load or offline state for the list. |
| Progress | Loading line, charts, weight, a slate explanation for a pause | 30-day charts are a Pro upsell. No offline state. The calendar hides in calm mode. |
| Timer | Start, end, history empty copy | No load or failure state. Faith hides the stage track (line 278), which matches the rule. Getting here costs a tap from Today. |
| Snap | Photo, barcode, search, describe, label, consent, quality warning, calm errors, a manual fallback | Camera startup has no dedicated permission-denied screen beyond the error line. Search errors can wipe packaged hits while keeping dishes (lines 244–252). **Log it** writes immediately and skips the editor (lines 675–682), so a wrong local dish is one tap from the log. |
| Me | Every major setting is reachable | Twenty rows. Coach, circles, and recipes are peers of About. A new person will not find them. |
| Account | Consent, backup, export, delete | Backup explains the offline case. Delete clears the phone log and the backup (`me_hub.dart` lines 126–139, `account.dart` lines 109–120) and does not call circle deletion. |
| Pro | Store price copy, restore | Fine if the offer stays here and off the first fast. |
| Fasting | Protocol, window, Ramadan auto / on / off, city | No other observance, despite the positioning note. |
| Food | Cuisine chips, diet tags including vegetarian, vegan, jain, halal | Names are English only. Diet tags filter search. They are not a coloured judgment on a plate. |
| Reminders | Window, water, quiet hours | Copy is not yet “say less after the person already did the thing.” |
| Gentle | The four safety switches live together | Re-teaching is possible. Good. |
| Devices | Health and wear | The gateway exists. The page cannot show a person what will be written before they connect. |
| Coach | Consent and an offline note | Locked to Pro. Easy to feel like the fast itself is locked if the row is prominent. |
| Circles | A small share: fasting, finished, or quiet | Offline copy exists. Cheers are in the rules and in a parallel stream. |
| Recipes, lessons, plan, drinks, measures, report, pebbles, privacy, credits | Each has a job and mostly calm empty copy | Buried. Privacy in the app does not name a contact (`privacy_page.dart`). |

Sheets worth keeping: meal editor, fast editor, weight, label food, AI consent, protocol. They use one sheet pattern. The meal sheet is the longest, and it is the right place for a correction, so it should stay one screen rather than a wizard.

### Tone check against the rules

- Gentle hides the timer digits on Today and the kcal line in the editor (`meal_editor.dart` line 331, gated by `_calm`).
- Faith and Gentle share `hideScores`. The Ramadan chip is a calendar icon and a line of text, not an illustration (`ramadan_chip.dart`).
- Red exists as `SnapTokens.error` (`tokens.dart` line 23) and is used for a real failure such as “Not food” (`meal_editor.dart` line 207). Day marks stay on `SnapTokens.pause`. That split matches `flutter_app/docs/ui-standards.md`.
- Stage notes and lessons need to stay descriptive. A stage called fat-burning, or a sentence that promises weight loss, would break the medical-claim rule. Zero and Fastic lean on that language. SnapFast should keep stage copy as “what some people notice,” with the existing not-advice line.

---

## 3. Architecture and code quality

### State

Riverpod holds settings and the database streams (`flutter_app/lib/state/providers.dart`, 133 lines). Production overrides the memory defaults in `main.dart` lines 37–42. Screens then call `dbProvider` directly for inserts. Snap keeps camera, tabs, and the in-flight JPEG in `setState` on a 746-line `ConsumerStatefulWidget` (`snap_screen.dart`). Today is 953 lines, Journal 894, Me pages 1,368. Those four files are the app.

This is workable for a small team and brittle for seven parallel editors. A change to “save a meal” has to be repeated in the snap sheet, the search **Log it** path, Today’s replace path, and Journal.

### Layering

Intended split: `domain/`, `data/`, `features/`, `platform/`, `widgets/`.

Breaks that matter:

- Feature screens construct fasting status and write rows (`snap_screen.dart` lines 356–365 and 388–397).
- `domain/export.dart` line 3 imports `data/db.dart`. The same drift row types leak into other domain files (`feel_insight.dart`, `meal_favorites.dart`, `week_stats.dart`). Domain logic is harder to test without the database types.
- Widgets call haptics in `platform/`. That is a small break. The meal-write break is the one that causes bugs.

There is no meal repository. `CircleStore`, `CoachGateway`, `SettingsStore`, `BillingGateway`, and `HealthGateway` do have interfaces, and tests use the memory versions. Follow that pattern for meals.

### Testability

`flutter_app/test/` has a wide domain and widget suite: fasting, vision parsing with a mock HTTP client, backup crypto, tone and accessibility, and an in-memory database. That is a strength.

Gaps:

- `firestore.rules` has no emulator test. `rules_test.dart` is a domain test, not a rules test.
- `FirestoreCircleStore`, `PluginBillingGateway`, and `AccountService` upload / download are untested against a backend.
- Nothing fails the build if a new snap forgets `photoPath`.

`data/db.g.dart` is generated (about 5,700 lines) and should stay out of hand edits.

### Dead code and drift between docs

- The repo root `README.md` still describes the Kotlin app as version 1.3.0 with ML Kit and “no analytics.” The Flutter app is 2.21.0 and can send optional crash reports.
- `flutter_app/README.md` still says the staging version name is `2.0.0-staging`.
- Privacy is three files: `docs/privacy.md` (says “2.11 app”), `docs/privacy-policy.md`, and `docs/PRIVACY_POLICY.md` (Kotlin-era). The in-app page is a fourth, shorter text (`surface_copy.dart` lines 43–49).
- `docs/POSITIONING.md` lists Navratri, Ekadashi, and Lent. `Settings.observances` is stored (`settings.dart` line 132) and only Ramadan is read (`platform/host.dart` lines 146–147). No screen edits that set.
- A search for `TODO` / `FIXME` in Dart sources did not find a backlog. The gaps are undocumented, not marked.
- The Kotlin tree under `app/` is still in the repo. `flutter_app/README.md` says it is unchanged. It confuses every new reader, including agents.

`table_calendar` is used (`widgets/month_calendar.dart`). It is not dead. `forui` is the widget library, and `material_ui` still supplies `ThemeData` and a progress indicator (`app.dart`, `tokens.dart`, `enhanced_buttons.dart`). Two design systems is a dependency to plan an exit from, not an emergency.

### Dependency health

`pubspec.yaml` pins current majors: Riverpod 3, go_router 18, Drift 2.35, Forui 0.28, Firebase Core 5 / Auth 7 / Firestore 7, Sentry 10, `health` 14, `home_widget` 0.10, `pointycastle` 4. This audit did not run `flutter pub outdated`, so no package is called abandoned here.

The health risk is the size of the set. Camera, mobile scanner, image decoding, Firebase, Health Connect, Wearable, home widget, and two UI kits all land in the binary. `pointycastle` is justified: backup uses AES-GCM and PBKDF2 (`domain/backup.dart`). Keep it reviewed when the backup format changes. There is no `dependency_overrides` block.

### Security and privacy

**Secrets.** Firebase and the optional Sentry DSN come from `--dart-define` (`config.dart` lines 15–39). No production key is hardcoded in the Flutter tree. The vision URL defaults to the public worker `https://snapfast-vision.snapfast-mohanashyam.workers.dev` (lines 21–24). That host is not a secret. Treat anything compiled into the APK as public.

**What leaves the phone.** A meal JPEG, a typed description, a voice transcript, or a label image is base64 JSON to that worker (`data/vision_client.dart`). Consent copy says “a cloud model” and does not name the operator or the country (`surface_copy.dart` lines 51–52). `docs/privacy.md` lines 11–18 does name xAI and says zero-data retention is not a promise until the account setting is on. The in-app text is behind the longer doc.

**Anonymous identity.** If Firebase is configured, the first estimate signs the person in anonymously so the worker can key a quota (`account.dart` lines 52–65). That creates a cloud identity as a side effect of a photo. The consent sheet does not say so.

**Firestore rules** default to deny (`firestore.rules` line 173). Backup chunks are owner-only, size-capped, and refuse anonymous users (lines 25–43). Circle pulses may carry only `share` and `status` (lines 13–22). That is a strong shape.

Two holes:

- Any signed-in user, including an anonymous one, may `get` an invite document whose id is 8 characters (lines 140–141). List is denied, so this is guessing, not browsing. Eight-character codes are still guessable without an app-side throttle in these rules.
- `deleteAccount` removes backup chunks and the Firebase user (`account.dart` lines 109–120). `deleteSignedInAccount` then clears the local database (`me_hub.dart` lines 126–139). Neither path calls `CircleStore.deleteMyData` (`circle_store.dart` lines 149 and 283). A deleted account can leave a name and a pulse in a circle.

**Device backup.** `android/app/src/main/AndroidManifest.xml` does not set `android:allowBackup="false"`. The platform default allows backup. The privacy sentence says the log stays on the phone unless the person taps Back up. Auto backup can copy the Drift file to the user’s Google account without that tap.

**Crash reports.** Opt-in, `sendDefaultPii` false, scrubbed (`platform/crash_report.dart`). Good. The root README’s “no analytics” line is stale.

**Release signing.** If `SNAPFAST_KEYSTORE` is empty, the release build type uses the debug signing config (`android/app/build.gradle.kts` lines 56–63). A release built in a hurry is a debug-signed release.

### India DPDP, the basics

The Digital Personal Data Protection Act, 2023 expects a notice of purpose, consent that is specific and informed, a way to access and erase, a grievance path, extra care for anyone under 18, and a story for data that leaves India. This is an engineering reading, not a legal opinion. A lawyer should review the published policy before Play or the App Store.

| Expectation | What the code does | Gap |
| --- | --- | --- |
| Notice before collection | Vision consent and the privacy page | The notice does not name the model provider, the worker host, or the anonymous Firebase user |
| Purpose limit | Circle pulses are two fields. Coach context is opt-in | Anonymous auth is reused for quota, which is a second purpose |
| Erasure | Local clear plus backup delete | Circle membership, invites, and device backup can remain |
| Children | Age is a field, default 30 | No under-18 stop, and no parental path. A fasting app should not take a child’s log on the same consent as an adult |
| Grievance | Not in `privacy_page.dart` | Add a contact before publishing. Do not invent one in the app until it is real |
| Cross-border | Default worker URL, then the model | Say that the estimate is processed outside the phone, and where, in the consent sheet |

Do not add advertising identifiers. The current “no ads” stance is also the simplest DPDP story.

### Build, size, startup

- `minSdk` 26, `compileSdk` 37, flavors `staging` and `prod` (`build.gradle.kts` lines 10–43). No `minifyEnabled` or ABI splits are declared in that file. Release shrinking may still be applied by the Flutter Gradle plugin; it is not visible here, so it should not be assumed.
- iOS deployment target for the runner is 15.0. Live Activity needs 16.2, and the Swift code already gates on that (`ios/Runner/LiveSpeech.swift` lines 29–31).
- Bundled weight, from the files on disk: Fraunces 360,440 bytes, Outfit 110,884 bytes, `dishes.json` 112,602, `regional_dishes.json` 37,551, lessons 17,920, recipes 20,340. Fonts and the two JSON books are the Dart-side bulk. Camera, ML-free scanning, and Firebase dominate the native side. No APK was built for this audit.
- Startup blocks the first frame (`main.dart` lines 15–36): shared preferences, Drift open, and, when configured, `Firebase.initializeApp` plus App Check, then optional Sentry. The shell cannot paint until that chain finishes. App Check on a cold start is the piece most likely to feel like a hang, and a snap still works without it if the defines are absent.

`HomeBridge.updateWidget` passes only the Android class name (`home_bridge.dart` lines 11–16). The iOS widget and Live Activity are updated on another channel (`LiveSpeech.swift` lines 25–32). Two writers, one pair of UserDefaults keys. The parallel widget work should pick one writer.

---

## 4. Ideas worth doing that are easy to miss

Each idea stays inside the product rules. Sample lines are the voice to use.

### A window wrapped around one fixed meal

BodyFast’s public criticism is a plan that ignores dinner with other people. Ask once: “Which meal should stay put?” Store that slot. Place the eating window so it covers it. When travel shifts the clock, offer “Shift today” rather than marking a miss.

Copy: “Dinner stays at 8. The window wraps around it.”

Gentle: say “the evening meal,” not a clock, when numbers are hidden.

### Hindi and Tamil as search aliases only

The UI stays English. Add `hi` and `ta` strings on dish rows, used only by search. A query in Devanagari or Tamil script returns the English row (“Idli”, “Sambar”), with the place line that already exists (`snap_screen.dart` lines 670–671). Do not switch the locale. Do not show a bilingual UI. Roman spellings (`idli`, `dosai`, `sambar`) belong in the same alias list, because that is how most people type.

This is a search index, not a translation project. `docs/LOCALIZATION_REVIEW.md` can stay a separate decision.

### A plain fasting calendar

Ramadan already has a city, suhoor, and iftar, as text. Extend `observances` to a few dated patterns the positioning note already names, drawn as dates and eating notes:

- A nine-night pattern, with a vrat-tagged dish filter (the `vrat` tag is already on some rows).
- An eleventh-day pattern.
- A spring long-observance pattern.
- Ramadan, as now.

No deity art, no scripture, no scoring of who fasted “correctly.” Faith mode keeps points off. The chip stays a calendar icon and a sentence, like `RamadanChip`.

Copy: “A fasting pattern is on today. Meals that fit it are marked in search.”

People who do not use the calendar never see it. It is off until chosen, the way Ramadan mode can be turned off (`me_pages.dart` around the Ramadan mode control).

### Thali, roti, and the dabba

Indian plates break photo apps because one picture is several foods, and the unit is a roti or a katori, not a gram. The editor already has items and portions. Add household units next to grams, and a “shared plate” action: one photo, the person marks the foods, then keeps only their share. Log the share.

“Same as yesterday” for a tiffin should duplicate the items and leave the photo behind on purpose (`persist.dart` lines 25–26 already drops the photo on duplicate). Say that in the button: “Log the same foods.”

Do not score the thali.

### On-device first, cloud second

Speech is already on device. Meal vision is not.

Before upload:

1. A small on-device check answers only “food or not.” Non-food never leaves the phone. HealthifyMe’s public description claims this filter. SnapFast should do it and show it.
2. If the dish book matches the hint or a previous correction, use the book and skip the network. Label the row “From your dishes” versus “Estimated.”
3. Send the JPEG only when the person has agreed and the local match is weak.

Keep the model’s limits in the consent line. Do not say the estimate is accurate. Do not promise that the provider stores nothing until that account setting is actually on (`docs/privacy.md` lines 17–18).

The parallel accuracy work can own the model prompt and the veg / non-veg palette. The product rule for that palette: a quiet mark for household preference, using the tags already in `me_pages.dart` line 690. Gentle may hide it. It is not a moral score, and it is not red when the plate is mixed.

### Reminders that stop when the day is handled

The reminder stack can already name the window, water, and suhoor / iftar (`platform/reminders.dart`). Make it situational:

- If the fast is already started, do not also ask them to start.
- If water is logged, skip the water nudge.
- Quiet hours stay.
- One notification, not a sequence.

Copy: “The window is open.” Never “You missed it.”

A missed reminder is slate if it is drawn at all.

### Health Connect and HealthKit, narrowly

The gateway can already plan meals, water, and weight in and out (`health_sync.dart` lines 40–79). Ship that, and show the list before connect: “SnapFast will write meals, water, and weight. It will read weight.”

Do not import step calories as permission to eat more. That pattern shows up in Cal AI reviews as a mismatch, and it pushes a medical-ish energy balance SnapFast should not claim. Pregnancy and Gentle should write nothing about a target.

### Widgets, the watch, and the lock screen

Android `FastingWidget`, the iOS widget, and the Live Activity already exist. The parallel streams own the polish. The product bar:

- Title and detail only. Gentle sends “Fasting” or “Eating,” not a duration (`home_bridge.dart` is a string push, so the caller decides).
- Tap opens Today, not a paywall.
- The watch face uses the same two words.
- One code path writes the strings, so Android and iOS cannot drift.

### Growth that stays at zero guilt

The circle rules already forbid a ranking collection (`firestore.rules` lines 2–3). Keep it that way.

Loops that fit:

- **Cook it again.** A pinned meal becomes a one-tap log. The pin control is already in the editor (`meal_editor.dart` lines 185–198). Put pins on Today.
- **Hand a page to a clinician.** The report is made on the phone. The page says it is a log, not advice. No predicted weight.
- **Share a window, not a weight.** The rhythm card should export the eating pattern and nothing else. Faith and Gentle export words, not figures (`domain/rhythm_share.dart` already aims at that).
- **A circle cheer** means “I saw you,” not “you are ahead.” The parallel cheers work should keep kind as the only kind.

Loops to refuse: public streaks, before/after bodies, referral credit that requires a friend’s weight, and any challenge that charges money when someone stops.

### Personalization with a reason

`docs/POSITIONING.md` promises a reason on every personal card. There is no such control in the Flutter screens. When a card appears because of the quiz, the city, or a diet tag, add one text button: “Why this is here.” The answer is computed locally: “You set dinner as your main meal” or “Your search is set to Tamil Nadu.” If the reason cannot be said in one sentence, do not show the card.

### What not to build

- GLP-1 dose logs, symptom scores, or “fat-burning mode.”
- Reading the camera roll.
- A leaderboard.
- A second language for the whole UI, until a human review exists. Search aliases are the exception above.
- A human coach marketplace. It pulls SnapFast into medical-device expectations it should not carry.

---

## 5. Roadmap

Impact is how much a weekly user would feel it. Effort is how much of the Flutter tree moves. Risk is trust, privacy, or store-policy risk. Dependencies name other work already in flight.

### Quick wins

| Item | Impact | Effort | Risk | Dependencies |
| --- | --- | --- | --- | --- |
| Write the JPEG into app storage and set `photoPath` in `mealCompanion` | High. The journal shelf starts working | Small | Low. Photos stay on device. The backup comment already keeps photos out of the preference keys (`backup.dart` line 99). Do not add the JPEG bytes to the backup document | Reliability stream should confirm it does not already do this |
| Call `noteScan` only after a successful save, not when the estimate returns | High. Free scans match the person’s intent | Small | Low | None |
| Onboarding: **Just start** plus acknowledgement, and skipped body fields stay empty | High. Fewer people drop, and targets stop lying | Small | Low. Targets need an “not set yet” state on Today | None |
| `android:allowBackup="false"` (or an exclude rule for the database) | High for trust, quiet in the UI | Small | Medium. People who relied on Google’s automatic restore would use the in-app backup instead. Say that in Me | None |
| Account delete also calls `CircleStore.deleteMyData` | High for the people who used circles | Small | Low | Circles cheers stream, so the delete path is not edited blind |
| Consent sheet names the worker and the model, and says an anonymous id may be created for the quota | High for DPDP honesty | Small | Low. A lawyer should read the sentence | None |
| Let `/me/...` deep links and a future invite link through the router allow-list | Medium | Small | Low | None |
| One English line on Today when the device is offline: the dish book still logs | Medium | Small | Low | None |

### Next sprint

| Item | Impact | Effort | Risk | Dependencies |
| --- | --- | --- | --- | --- |
| Hindi and Tamil search aliases, English rows on screen | High in India | Medium. Data entry, not UI translation | Low if the UI language does not change | Food-accuracy stream, so aliases are not overwritten by palette work |
| Fixed-meal window: one slot the fast wraps around | High. This is the BodyFast gap | Medium | Low. Gentle copy must avoid a clock | None |
| Household units (roti, katori, piece) and a shared-plate share | High for Indian meals | Medium | Medium. Bad units would be worse than grams. Ship a short list | Accuracy stream owns recognition. This owns the editor |
| On-device food / not-food gate before upload | High for privacy and for wasted scans | Medium | Medium. A weak gate that blocks real food is frustrating. Fail open to “ask the person” | Accuracy stream |
| Observance calendar wired to `Settings.observances`, text only | High for the positioning promise | Medium | Medium. Dates and names need a cultural review. No imagery, no rulings | Faith copy review |
| Health write list shown before connect: meals, water, weight out, weight in | Medium | Medium | Medium. Mis-declared Health Connect data is a Play policy issue | Devices page |
| Regroup Me so Coach, Circles, Recipes, and the plan are not twenty rows down | Medium | Medium | Low | Visual polish stream, so the hub is not restyled twice |
| Firestore rules tests, and a note that invite `get` needs a server throttle | Medium | Medium | Low | None |
| Paint the shell before Firebase and App Check finish | Medium. Cold start | Medium | Medium. Account-dependent UI must tolerate “not ready” | Reliability stream |
| Replace “closest database match” regional rows with sourced portions, starting with South and North Indian everyday dishes | High | Large data work, small code | Medium. Wrong kcal is the HealthifyMe complaint. Cite the source on the row | Food data, not the vision prompt |

### Later

| Item | Impact | Effort | Risk | Dependencies |
| --- | --- | --- | --- | --- |
| Local dish match that skips the cloud when confidence is high, labeled “From your dishes” | High | Large | Medium. A silent local miss is worse than a slow cloud guess | On-device gate, dish book quality |
| Prove the watch, the home widget, and the Live Activity on devices, with one writer and Gentle strings | High once the scaffolds exist | Medium after the parallel streams land | Low if the strings stay short | Android widget, iOS widget, Live Activity streams |
| Situational reminders | Medium | Medium | Medium. Extra notifications are the Simple complaint. Default to fewer | Reminder page |
| “Why this is here” on personal cards | Medium | Medium | Low | Personalization only after the fixed-meal and cuisine choices exist |
| Clinician page from the existing report, still not advice | Medium | Small once the report is trusted | Medium. Store health-app declarations. No predictions | Report page |
| Retire the Kotlin `app/` tree from the default docs, or mark it archived in the root README | Low for users, high for the team | Small | Low | None |
| Full UI localization | Unknown until a reviewer exists | Large | High if machine copy ships | Separate from search aliases |

### Suggested order

Do the quick wins first. They make the current app tell the truth: the photo remains, the scan is spent on a saved meal, the body is not invented, and delete means delete.

Then the India-specific sprint: aliases, the fixed meal, household units, and honest dish portions. That is the gap HealthifyMe and Cal AI leave open, and it does not require their gallery scan or their subscription wall.

Widgets, cheers, reflection, and the vision palette stay with the streams already on them. This roadmap only asks those streams to meet the tone rules and to leave a single writer for home-screen strings.

---

## Sources

Competitor pages, read as public listings and reporting, not as measured benchmarks:

- Zero: [App Store](https://apps.apple.com/us/app/zero-fasting-food-tracker/id1168348542), [Google Play](https://play.google.com/store/apps/details?id=com.zerofasting.zero)
- Fastic: [Google Play](https://play.google.com/store/apps/details?id=de.fastic.app), [Giga](https://www.giga.de/tech/erfahrungen-mit-der-fastic-app-wie-serioes-ist-der-smarte-ernaehrungscoach--01KE73ARVWFR0G1KKDMA0M25TY), [Konsument](https://konsument.at/fastic-abofalle-mit-diaet-app-kostenlos-abnehmen/69501)
- Simple: [Fortune](https://fortune.com/article/simple-app-review/), [Autonomous](https://www.autonomous.ai/ourblog/simple-app-review-for-weight-loss-and-intermittent-fasting)
- BodyFast: [Help center](https://help.bodyfast.app/hc/en-001/articles/34674242393746-What-are-the-benefits-of-the-BodyFast-Coach), [App Store](https://apps.apple.com/us/app/bodyfast-intermittent-fasting/id1189568780), [Google Play](https://play.google.com/store/apps/details?id=com.bodyfast)
- HealthifyMe: [App Store](https://apps.apple.com/in/app/healthify-ai-calorie-tracker/id943712366), [Indian Express](https://indianexpress.com/article/technology/artificial-intelligence/healthifyme-snap-ai-calorie-tracking-8951205/)
- MyFitnessPal: [Barcode help](https://support.myfitnesspal.com/hc/en-us/articles/360032624771-How-to-use-the-Barcode-Scanner), [Google Play](https://play.google.com/store/apps/details?id=com.myfitnesspal.android)
- Cal AI: [App Store](https://apps.apple.com/us/app/cal-ai-calorie-tracker/id6480417616)

In-repo context: `docs/POSITIONING.md`, `docs/privacy.md`, `flutter_app/docs/ui-standards.md`.
