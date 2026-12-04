# Plan

Derived only from `findings.csv`. Rank is severity × impact / effort.

Severity: Critical 4, High 3, Medium 2, Low 1. Impact: 3, 2, or 1, as stored in the log. Effort: S = 1, M = 2, L = 3. External rows are not given a code rank. They stay a checklist, because no change in this repo finishes them.

## Order

| Rank | Id | Severity | What | Band |
| --- | --- | --- | --- | --- |
| 9 | F01 | High | Protocol chips clip | P0 |
| 9 | F03 | High | Restore under the tab bar | P0 |
| 9 | F23 | High | Account import starts under the tab bar | P0 |
| 4.5 | F02 | High | Running fast described as an eating window | P0 |
| 4.5 | F04 | High | deleteAccount has no caller | P0 |
| 4 | F05 | Medium | Fast complete sheet missing from the capture | P1 |
| 4 | F06 | Medium | Welcome empty field | P1 |
| 4 | F07 | Medium | Start and end have no undo | P1 |
| 4 | F08 | Medium | Weekday target under 48 dp at 360 | P1 |
| 4 | F09 | Medium | Miss and rest share one slate | P1 |
| 2 | F10 | Medium | Curve below the fold, one rise | P1 |
| 2 | F11 | Medium | Me list is one long column | P1 |
| 1 | F12 | Low | "1 meals" | P2 |
| 1 | F13 | Low | Outline buttons in the rhythm card | P2 |
| 1 | F14 | Low | Pause slate fails 4.5:1 as text | P2 |
| 0.5 | F15 | Low | No crash reporter | P2 |
| 0.67 | F16 | Low | No month calendar | P2 |

P0 is rank at least 4.5. P1 is rank from 2 to 4. P2 is below 2. Three pull requests, each from `v1.3-wip`, not stacked.

## PR 1 — Today says one thing

Off `v1.3-wip`. Findings F01, F02, F03, F05, F07, F08, F23.

Acceptance:

- At 360×800 every protocol name, including OMAD, is fully inside the sheet, and the sheet does not cover the rhythm sentence.
- While `activeFastStartMs` is set, the line under the ring and the rhythm card describe the fast. They do not say the eating window is open.
- On the paywall at 360×800, Restore purchases is fully above the tab bar in both themes. On Account, the import section is fully above the tab bar too.
- End fast that meets the target leaves the Fast complete sheet on screen until it is dismissed. Faith and gentle keep the existing short toast.
- Start fast and End fast can be undone, or they ask before they commit.
- A widget test at 360 checks that the weekday letters are not clipped. Where a slot is under 48 dp the test records that, and a 48 dp target is used wherever the slot is at least 48.
- `flutter analyze` is clean and the existing suite passes. Missed days stay `#6B7785`.

## PR 2 — First screen and the week

Off `v1.3-wip`. Findings F06, F09, F10, F11, F12.

Acceptance:

- On a 360×800 and a 412×915 welcome step, the ring sits under the sentence. The empty band is gone.
- A rest day and a missed day can be told apart by shape. Both stay slate. Neither is red or an X.
- The calorie curve is visible on the first Progress view at 360×800, and a sample week with one meal is not drawn as a single spike with no neighbours.
- Me is grouped into account, body, and extras. Every current route is still one tap away.
- A count of one meal reads as a singular.
- Gentle still hides digits. Faith still has no religious image. `flutter analyze` is clean and the suite passes.

## PR 3 — Delete, and honest blocked states

Off `v1.3-wip`. Finding F04, plus the copy that F17 and F18 already imply on the page.

Acceptance:

- Account has a labeled control that calls `deleteAccount` and clears the local database. It asks before it runs.
- When Firebase is not configured, Circles and Backup say they are offline and do not offer a path that cannot finish.
- When the billing gateway returns no product, Continue says the store has no plan yet. It does not invent a price.
- No analytics SDK is added in this PR. F15 stays a decision, not a dependency.
- `flutter analyze` is clean and the suite passes.

## P2, not in these three

F13 outline buttons, F14 do not set body text in `#6B7785`, F16 a month calendar, F15 a crash reporter if one is wanted later. The decorative themes in `docs/ROADMAP.md` stay unbuilt. Faith does not gain an image.

## Not a pull request

These stay with the account owner. The app already has the call sites.

- F17. Create `snapfast_premium` (monthly and yearly) and `snapfast_lifetime` in Play Console. Add closed-test testers.
- F18. Deploy `firestore.rules`. Set `CIRCLE_EMAIL_LINK_URL` to an https continue URL. Publish `docs/privacy.md`.
- F19. Turn on `APP_CHECK_VERIFY` and set `FIREBASE_PROJECT_NUMBER` only after debug tokens succeed.
- F20. Add the watchOS target on a Mac. Upload the Wear OS build as a form factor.
- F21. Create the Apple App Group `group.com.snapfast.app`.
- F22. Redeploy the vision worker so `/coach` and the token cap match the app.

## Summary scores

Means from `rubric-scores.csv`. Nielsen is ten scores. Visual is seven. WCAG is seven. The scale is 1–5.

| Id | Surface | Nielsen | Visual | WCAG |
| --- | --- | --- | --- | --- |
| S01 | Onboarding welcome | 3.50 | 3.86 | 4.14 |
| S02 | Onboarding wake | 3.60 | 4.00 | 4.14 |
| S03 | Onboarding modes | 3.60 | 4.00 | 4.14 |
| S04 | Onboarding health | 3.60 | 4.00 | 4.14 |
| S05 | Onboarding body | 3.60 | 4.00 | 4.14 |
| S06 | Onboarding plan | 3.60 | 4.00 | 4.14 |
| S07 | Today eating | 3.40 | 4.14 | 4.00 |
| S08 | Today start-fast | 3.40 | 4.14 | 4.00 |
| S09 | Today running | 3.20 | 4.14 | 4.00 |
| S10 | Today after end | 3.30 | 4.14 | 4.00 |
| S11 | Today empty | 3.40 | 4.14 | 4.00 |
| S12 | Today with history | 3.40 | 4.14 | 4.00 |
| S13 | Today gentle | 3.60 | 4.14 | 4.00 |
| S14 | Today faith | 3.60 | 4.29 | 4.00 |
| S15 | Journal | 3.50 | 4.14 | 4.29 |
| S16 | Journal empty | 3.60 | 4.14 | 4.29 |
| S17 | Progress | 3.50 | 4.00 | 4.29 |
| S18 | Progress empty | 3.60 | 4.14 | 4.29 |
| S19 | Timer | 3.60 | 4.14 | 4.29 |
| S20 | Me | 3.60 | 4.14 | 4.29 |
| S21 | Account and backup | 3.60 | 4.14 | 4.00 |
| S22 | Paywall | 3.40 | 4.00 | 4.00 |
| S23 | Fasting settings | 3.60 | 4.14 | 4.00 |
| S24 | Food and cuisines | 3.60 | 4.14 | 4.00 |
| S25 | Appearance | 3.60 | 4.14 | 4.00 |
| S26 | Reminders | 3.60 | 4.14 | 4.00 |
| S27 | Gentle settings | 3.60 | 4.14 | 4.00 |
| S28 | Health and wear | 3.60 | 4.14 | 4.00 |
| S29 | About and credits | 3.60 | 4.14 | 4.00 |
| S30 | Privacy | 3.60 | 4.14 | 4.00 |
| S31 | Lessons | 3.60 | 4.14 | 4.00 |
| S32 | Lessons failed | 3.70 | 4.14 | 4.00 |
| S33 | Program | 3.60 | 4.14 | 4.00 |
| S34 | Drinks | 3.60 | 4.14 | 4.00 |
| S35 | Coach | 3.60 | 4.14 | 4.00 |
| S36 | Recipes | 3.60 | 4.14 | 4.00 |
| S37 | Measures | 3.60 | 4.14 | 4.00 |
| S38 | Report | 3.60 | 4.14 | 4.00 |
| S39 | Circles | 3.50 | 4.14 | 4.00 |
| S40 | Challenges | 3.60 | 4.14 | 4.00 |
| S41 | Snap | 3.70 | 4.14 | 4.00 |
| S42 | Meal editor | 3.70 | 4.14 | 3.86 |
| H01 | Protocol sheet | 3.50 | 3.57 | 3.57 |
| H02–H17 | Other sheets | 3.70 | 4.14 | 3.86 |

The lowest scores are the welcome step, the running-fast screen, the paywall, and the protocol sheet. That matches F01, F02, F03, and F06.
