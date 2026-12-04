# Inventory

Build: 2.13.0+38, commit `037c021` on `v1.3-wip`. This file lists every screen, sheet, and feature the later documents score. Nothing after this file samples that list.

Renders: `ui-audit-v4/before/360x800/` (33 named states, light and dark) and `ui-audit-v4/before/412x915/` (11 named states, light and dark). Contact sheet: `ui-audit-v4/contact-sheet.png`. The 412 pass is the core set only: welcome, the Today states, the protocol sheet, Journal, Progress, and the paywall. The 360 pass is the full named set below, plus the nested Me pages that were added after the first pass (`account`, `food`, `reminders`, `devices`, `credits`, `privacy`, `program`, `drinks`, `measures`, `report`).

Contrast used everywhere was computed from `SnapTokens`, not judged from the PNG:

| Pair | Ratio | WCAG |
| --- | --- | --- |
| `#12161C` on `#F3F5F7` | 16.60 | text AA |
| `#5C6B7A` on `#F3F5F7` | 5.00 | text AA |
| `#5C6B7A` on `#FFFFFF` | 5.47 | text AA |
| `#6B7785` on `#F3F5F7` | 4.17 | fails 4.5 text, passes 3.0 UI |
| `#8B97A6` on `#F3F5F7` | 2.72 | fails 3.0 |
| `#FFFFFF` on `#0E7A56` | 5.33 | text AA |
| `#06281A` on `#1FBF86` | 6.68 | text AA |
| `#F2F5F7` on `#0A0D10` | 17.79 | text AA |
| `#8B97A6` on `#0A0D10` | 6.56 | text AA |
| `#6B7785` on `#0A0D10` | 4.27 | fails 4.5 text, passes 3.0 UI |
| `#F2F5F7` on `#1FBF86` | 2.17 | fails. The dark button does not use this pair |

`pauseLight` (`#8B97A6`) is not the weekday colour. The stones use `SnapTokens.pause`.

## Screens

Every route in `flutter_app/lib/router.dart` lines 43–80. Each Me child is linked from `me_screen.dart` lines 63–176. Unknown paths redirect to `/today`. No route is unlinked.

| Id | Route | Widget | States |
| --- | --- | --- | --- |
| S01 | `/onboarding` step 0 | `OnboardingScreen._welcome` | first open |
| S02 | `/onboarding` step 1 | `_feelWake` | |
| S03 | `/onboarding` step 2 | `_modes` | |
| S04 | `/onboarding` step 3 | `_health` | acknowledgement required |
| S05 | `/onboarding` step 4 | `_body` | |
| S06 | `/onboarding` step 5 | `_plan` | |
| S07 | `/today` | `TodayScreen` | eating window open |
| S08 | `/today` | `TodayScreen` | window closed, Start fast |
| S09 | `/today` | `TodayScreen` | manual fast running |
| S10 | `/today` | `TodayScreen` | after End fast |
| S11 | `/today` | `TodayScreen` | no meals |
| S12 | `/today` | `TodayScreen` | meals on earlier days |
| S13 | `/today` | `TodayScreen` | gentle |
| S14 | `/today` | `TodayScreen` | faith |
| S15 | `/journal` | `JournalScreen` | day with a meal |
| S16 | `/journal` | `JournalScreen` | empty |
| S17 | `/progress` | `ProgressScreen` | week with meals |
| S18 | `/progress` | `ProgressScreen` | empty |
| S19 | `/timer` | `TimerScreen` | |
| S20 | `/me` | `MeScreen` | |
| S21 | `/me/account` | `AccountPage` | signed out |
| S22 | `/me/pro` | `ProPage` | premium off |
| S23 | `/me/fasting` | `FastingSettingsPage` | |
| S24 | `/me/food` | `FoodPage` | |
| S25 | `/me/appearance` | `AppearancePage` | |
| S26 | `/me/reminders` | `RemindersPage` | |
| S27 | `/me/gentle` | `GentlePage` | |
| S28 | `/me/devices` | `DevicesPage` | |
| S29 | `/me/credits` | `CreditsPage` | |
| S30 | `/me/privacy` | `PrivacyPage` | |
| S31 | `/me/lessons` | `LessonsPage` | loaded |
| S32 | `/me/lessons` | `LessonsPage` | source throws |
| S33 | `/me/program` | `ProgramPage` | |
| S34 | `/me/drinks` | `DrinksPage` | |
| S35 | `/me/coach` | `CoachPage` | consent off |
| S36 | `/me/recipes` | `RecipesPage` | |
| S37 | `/me/measures` | `MeasuresPage` | |
| S38 | `/me/report` | `ReportPage` | |
| S39 | `/me/circles` | `CirclesPage` | Firebase off |
| S40 | `/me/challenges` | `ChallengesPage` | |
| S41 | `/snap` | `SnapScreen` | offline message |
| S42 | meal editor | `MealEditor` | draft from search |

## Sheets

Every `showSnapSheet` call. The helper is `chrome.dart:190`.

| Id | Title | Opened from |
| --- | --- | --- |
| H01 | Protocol | `today_screen.dart:591` |
| H02 | Field guide | `today_screen.dart:626` |
| H03 | Today | `today_screen.dart:665` |
| H04 | Fast complete | `today_screen.dart:682` |
| H05 | Meal | `today_screen.dart:387`, `journal_screen.dart:597`, `snap_screen.dart:371` |
| H06 | Search meals | `journal_screen.dart:282` |
| H07 | Fast editor | `journal_screen.dart:540` |
| H08 | Weight | `progress_screen.dart:137` |
| H09 | This day / date | `progress_screen.dart:270` |
| H10 | Import fasts | `me_pages.dart:179` |
| H11 | City | `me_pages.dart:546` |
| H12 | Sign in | `onboarding_screen.dart:141` |
| H13 | Before an estimate | `snap_screen.dart:159` |
| H14 | Label | `snap_screen.dart:343` |
| H15 | Recipe plan | `recipes_page.dart:112` |
| H16 | Lesson | `learn_pages.dart:134` |
| H17 | This day (program) | `learn_pages.dart:382` |

No `showDialog` or `AlertDialog` call exists under `flutter_app/lib`.

## Features

The wiring matrix has one row for each of these. Roadmap items that are not built are included.

Fasting timer and stages. Protocols. Week history. Insights. Meal log. Calorie curve. Water. Weight. Fast edit and import. Vision estimate. Coach. Reminders. Android home widget. iOS home widget. Wear OS. watchOS. Health Connect. Circles. Challenges. Gentle. Faith. Ramadan text. Paywall. Play Billing. Restore. Firebase auth. Encrypted backup. App Check. Firestore rules. Analytics and crash reporting. Settings and appearance. Export. Delete account. Lessons. Program. Drinks. Recipes. Measures. Weekly report. Onboarding. v1.0 decorative themes (roadmap only). Legacy Kotlin tree (not the shipping app).
