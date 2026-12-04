# Wiring matrix

Status words: Wired, Partial, Stub, Backend-only, Blocked-external. Evidence is `file:line` on `037c021`.

| Feature | UI entry | State | Persistence | Backend | Tests | Status | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Fasting timer and stages | Today ring, `/timer` | `FastingEngine.status` | `activeFastStartMs`, `fasts` table | none | phase and layout tests | Wired | `today_screen.dart:426`, `fasting.dart:151` |
| Protocols | Protocol sheet H01 | `settings.protocolId` | settings JSON | none | protocol tests | Wired | `today_screen.dart:591` |
| Week history | Today stones, Journal strip | `FastingEngine.markDay` | meals and fasts | none | layout weekday test | Partial | `fasting.dart:270`. Seven days, not a month. Miss and rest share `#6B7785` |
| Insights | `/progress` | local queries | meals, fasts, weights | none | progress tests | Wired | `progress_screen.dart` |
| Meal log | Journal, Snap, meal sheet | `db.meals` | Drift | none for a hand log | journal tests | Wired | `journal_screen.dart:597` |
| Calorie curve | Progress chart | `_series` | meals | none | progress tests | Partial | `progress_screen.dart` chart. One meal draws one rise |
| Water | Today water row | meal or water rows | Drift | none | a11y water label | Wired | `today_screen.dart` water semantics |
| Weight | Weight sheet H08 | weights | Drift | none | progress tests | Wired | `progress_screen.dart:137` |
| Fast edit and import | Journal, Import sheet H10 | fast rows | Drift | none | journal tests | Wired | `journal_screen.dart:540`, `me_pages.dart:179` |
| Vision estimate | `/snap`, consent H13 | `visionConsent` | meal after save | worker URL | snap tests | Partial | `vision_client.dart`, `config.dart:21`. Worker does not verify the token |
| Coach | `/me/coach` | `coachConsent`, premium | none beyond settings | same worker | coach tests | Partial | `learn_pages.dart` coach route. Needs the worker redeploy for the live cap |
| Reminders | `/me/reminders` | `remindersOn` | settings | local notifications, not FCM | reminder tests | Wired | `host.dart` planner call, `me_pages.dart` notify-test |
| Android home widget | written from the host | snapshot | `HomeBridge` | Android `FastingWidget` | none on device | Partial | `home_bridge.dart:11`. Phone pushes. A launcher check is not in CI |
| iOS home widget | same bridge | snapshot | App Group id | WidgetKit | none | Blocked-external | `home_bridge.dart:13`. Needs `group.com.snapfast.app` on the Apple account |
| Wear OS | `/me/devices` wear-sync | `WatchSnapshot` | method channel | `MainActivity` data item | none on a watch | Partial | `watch_bridge.dart:12`, `MainActivity.kt` wear sync. Not uploaded as a Play form factor |
| watchOS | no phone button that opens a watch UI | `WatchBridge.swift` | none | not an Xcode target | none | Blocked-external | `docs/ios-readiness.md` |
| Health Connect | `/me/devices` | `healthSync` | Health Connect | device SDK | plugin tests with a fake | Partial | `me_hub.dart` connect and sync. Needs a device. Menstruation import was removed |
| Circles | `/me/circles` | `circleStoreProvider` | Firestore when configured | rules in repo | memory store tests | Blocked-external | `providers.dart:92` returns `OfflineCircleStore` when Firebase is off |
| Challenges | `/me/challenges` | `challengePlan` | settings JSON | none | challenge tests | Wired | `challenges_page.dart` |
| Gentle | Today and `/me/gentle` | `settings.gentle` | settings | none | gentle tests | Wired | `today_screen.dart` calm branch |
| Faith | Today | `settings.faith` | settings | none | faith semantics test | Wired | `a11y_test.dart` faith label. No religious image |
| Ramadan text | window copy | faith flag | none | none | copy tests | Wired | plain ASCII, no icon |
| Paywall UI | `/me/pro` | `BillingLogic` selection | premium flag | none for the layout | phase11 offer test | Wired | `pro_offer.dart`. Prices stay words until the store answers |
| Play Billing | Continue, Restore | `PluginBillingGateway` | Play | Play Console products | memory gateway tests | Blocked-external | `plugins.dart` buy and restore. Products `snapfast_premium` and `snapfast_lifetime` are not created |
| Firebase auth | `/me/account`, Sign in sheet | `AccountController` | Firebase Auth | project config | account tests with fakes | Partial | `account.dart:27`. Needs the four Firebase defines |
| Encrypted backup | Account page | upload and download | Firestore chunks | rules | backup tests | Partial | `account.dart` upload. Anonymous users are refused by the rules |
| App Check | sent as a header | `visionHeaders` | debug token | worker | none live | Partial | `main.dart:30`, `docs/app-check.md`. Verify stays off |
| Firestore rules | no screen | n/a | `firestore.rules` | not deployed from this repo by the app | rules file only | Backend-only | `firestore.rules` |
| Analytics and crash | none | none | none | none | none | Stub | `pubspec.yaml` has no Analytics, Crashlytics, or Sentry |
| Settings and appearance | `/me/appearance` | settings | settings JSON | none | theme tests | Wired | `me_pages.dart` appearance |
| Export | Account export | `exportLocal` | documents JSON and CSV | share sheet | export tests | Wired | `me_hub.dart` export |
| Delete account | no control | `deleteAccount` | would delete chunks and the user | Firebase | none | Backend-only | `account.dart:108`. The only match in `flutter_app` is the definition |
| Circle delete | Circles page | `deleteMyData` | circle membership | Firestore | circle tests | Wired | `circles_page.dart` when a circle exists. Offline store cannot reach a server |
| Lessons | `/me/lessons` | page state | bundled copy | none | lesson tests | Wired | `learn_pages.dart:113` sets the failed state |
| Program | `/me/program` | `programOn` | settings | none | program tests | Wired | `learn_pages.dart` program day sheet |
| Drinks | `/me/drinks` | local list | settings or bundled | none | drink tests | Wired | `drinks_page.dart` |
| Recipes | `/me/recipes` | local list | bundled | none | recipe tests | Wired | `recipes_page.dart:112` |
| Measures | `/me/measures` | local | settings | none | measure tests | Wired | `me_screen.dart:145` |
| Weekly report | `/me/report` | local query | Drift | none | report tests | Wired | `me_screen.dart:151` |
| Onboarding | `/onboarding` | `onboarded`, `healthAck` | settings | Sign in sheet is optional | widget_test health gate | Wired | `onboarding_screen.dart`. Decorative dial `onTap` is an empty closure |
| v1.0 themes | none | none | none | none | none | Stub | `docs/ROADMAP.md` plant, lantern, bubbles. Not built. Faith stays free of religious imagery |
| Legacy Kotlin app | `app/` | mock billing default | local | cloud stub | Kotlin tests | Stub | Not the 2.13 shipping app. Flutter billing is the real path |

Grep for `TODO`, `FIXME`, `UnimplementedError`, and `placeholder` in `flutter_app/lib` did not find a dead button. `server/index.js` still has a production-persist note. That server is not the Flutter billing path. The empty handler that remains is the decorative dial `onTap` on the welcome steps.
