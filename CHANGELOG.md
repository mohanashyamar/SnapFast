# Changelog

## 1.3.0
- **Snap accuracy:** portrait photos are rotated from EXIF before resize and preview. The long edge stays at 1024 px and the JPEG stays under 900 KB. Blur, darkness, and glare are checked before the paid request.
- **Macros:** an exact dish-database name can replace the model numbers. A loose name cannot. Extra oil stays at zero until the user picks an amount. Plates keep up to 8 items. The camera screen accepts a dish hint. Item grams can be edited on the result, and the breakdown is stored with the meal.
- **Quota:** a free scan is used only for a successful food analysis, on the phone and in the Worker. A timeout or HTTP 5xx is retried once.
- **Cleanup:** widgets and share cards use the same neutral night as Today for faith modes. Progress has no ad slot. Version 1.3.0.
- **Vision proxy:** the Worker at `https://snapfast-vision.snapfast-mohanashyam.workers.dev` was healthy on 1 Dec 2026 (`ready: true`, App Check staged and not verified, zero-data retention off). This repo does not bake that URL. Redeploy so the 8-item prompt and success-only quota match this release. The xAI key is not in the app.

## 2.5.0
- **Meals:** edit a logged meal's time and slot in the Meal Editor. From any past Journal day, Log for today copies items, macros, and an optional note onto today.
- **Rhythm:** set the preferred eating window and mark a guilt-free rest day from Today or Fasting. Faith previews suhoor and iftar. Gentle and Faith stay free of scores, streaks, and digits.
- **Share card:** the weekly rhythm card is theme-aware and includes the week's feel notes. Sheets keep one keyboard inset, a drag handle, and shared spacing.
- **Release:** version 2.5.0 (30). Camera is optional in the manifest. A calm error fallback replaces the red error screen. Schema stays at 4.

## Unreleased
- **Companion:** an online-only fasting companion. Questions go through a callable function that reads only the signed-in user's log. With no connection, the chat asks the person to connect. Version 2.38.0 (80), on top of 2.37.1.
- **Staging builds:** a `staging` build (`com.snapfast.app.staging`, launcher name SnapFast Staging, mock billing) can target the `snapfast-staging` Firebase project and be uploaded with Firebase App Distribution. Credentials stay in `local.properties`. See docs/STAGING_AND_DISTRIBUTION.md.
- **Grok meal photos:** online analysis is the default, through a SnapFast proxy. The xAI key is not in the app. Gemini is an optional alternate. A photo that is not food is rejected, including the blanket case that used to become Mixed meal. Offline, quota, and provider failures show an error instead of invented macros.

## 1.2.0 — 2026-11-05 ("Sky and light" redesign; prerelease)
- **Today is a sky:** a full-screen dawn, midday, dusk or night gradient that follows your fast, with a sun or moon on a thin arc, one big Fraunces number and a single pill Start/End button in thumb reach. Tap the arc to open the Timer.
- **A garden that only grows:** each kept fast adds a leaf, flower or star. It never shows zero and never shrinks. Faith modes get the same neutral night sky and moon for every tradition, with no points and no symbols.
- **Faith and traditions** (optional): Islamic, Hindu, Christian, Orthodox Christian, Jewish, Buddhist, Jain, Bahá'í, Other.
- **New screens:** a Journal timeline, a collection album with scalloped badges, a weekly reflection, and Credits and licences under Me.
- **5-step onboarding:** welcome, faith, numbers or Gentle, theme, then profile.
- **Paywall:** no more clipping, and "Not now" is as big as the purchase button.
- **Me** has no ad slot, and Settings groups are now pill rows with icons.
- **Look:** an original set of 39 duotone Petal icons, the Fraunces display font (OFL, Latin subset), body text at 18sp, an indigo night dark mode, and amber in place of red.
- **Widget:** new medium size, in sky colours.
- **Living sky:** soft drifting clouds, a sun or moon placed by the real time of day, and gentle parallax when you tilt the phone (off with reduced motion).
- **Fasting journey:** the fast stages drawn as a path through the night sky, with careful wording and a doctor note.
- **End of a fast:** a bloom, a few kind words, a reminder to break the fast gently, and a Share button.
- **Snap flow:** a full-screen capture view with corner framing, a hint pill, a big round shutter, Gallery and Barcode pills, and a skippable "Before you snap" checklist.
- **Meal result:** a round photo, the dish name in Fraunces, its weight, three macro rings that count up (none in Gentle), and a "What's on the plate" ring. Tap a slice to highlight that food. Each item is a pill row, and "Add to journal" stays pinned at the bottom.
- **Home:** today's meals as a timeline with photo thumbnails. A floating pill nav with a raised camera button in the centre (Today, Journal, Timer, Me).
- **Details:** rolling digits, a soft press scale on buttons, a sun pull-to-refresh, shimmer while loading, and predictive back. The ongoing notification now shows on the lock screen (with no progress bar in Gentle mode).
- Motion: spring arc, sky drift, and a glow with petals plus a light haptic when a fast ends. All of it stays still with Calm visuals or Remove animations.

## 1.1.1 — 2026-11-05 (platform polish; prerelease)
- **Match my phone:** optional wallpaper (Material You) colours, off by default. Faith season themes keep their palette.
- **Smoother motion:** M3 emphasized transitions, plus the fasting ring gliding from Today to the Timer. All of it is off when Calm visuals or the system's Remove animations is on.
- **Tablets and foldables:** a navigation rail replaces the bottom bar on wide screens.
- **Under the hood:** lifecycle-aware state collection (less work in the background).

## 1.1.0 — 2026-11-04 (v1.1a UI polish, photo calories, optional account; prerelease)
### New
- **Three tabs:** Today, Journal, Me. Settings moved under Me, in six groups that open and close.
- **Calmer Today:** one hero (your companion inside the fasting ring) with one big Start/End button; extras folded into "Today's notes". No ad on Today.
- **Design tokens:** larger type scale, two corner radii (12/20), 56 dp main buttons, 48 dp minimum touch targets.
- **Photo checks:** asks for a retake when a meal photo is too dark, has glare or is blurry.
- **Quicker photo calories:** one-tap portion chips, a "Cooked with oil, ghee or butter?" question, a cream switch for curries, desserts and drinks, and calories shown as a rounded range marked "estimate" (hidden in gentle mode).
- **Optional account:** Sign in with Google or email (Microsoft and Apple when set up). Keeps an end-to-end encrypted safe copy in Firestore, locked with your passphrase on the phone. Delete account also deletes the online copy. Hidden until Firebase is configured (docs/FIREBASE_SETUP.md); the app works fully signed out.
### Notes
- Added-fat values per dish are estimates **pending dietitian review**.
- Still to do: 5-step onboarding rebuild, full-screen paywall, medium widget.

## 0.9.1 — 2026-11-01 (Trust and safety, closed-testing candidate)
### New
- **Price up front:** the price, billing period and trial end date appear above every buy button, on the quiz result (a "Premium is optional" card) and on the welcome screen. Free features (timer, Ramadan and observance times, food preferences) are listed as always free.
- **Trial reminder:** a local notification 2 days before a trial ends; tapping it opens Google Play subscriptions. You can turn it off in Settings → Premium.
- **One-tap manage/cancel:** Settings → Premium → "Manage or cancel subscription" opens the Play subscriptions deep link.
- **Gentle support around food (eating-disorder safeguard):**
  - an optional question in the health check ("Yes" or "Not sure" turns it on); you can change it in Settings
  - turns on the gentle theme and hides calories, portions, averages and targets
  - caps fasts at 14 h (PLACEHOLDER pending a clinician) and blocks longer protocols and 5:2
  - removes "over target" tips
  - shows a helpline list by country
- **"What leaves your phone"** privacy screen: Gemini (only if you add a key), the cloud analyzer, Play Billing, App Check/anonymous sign-in, and crash logs (not collected).
- **Firebase App Check (Play Integrity) + anonymous sign-in** groundwork. It stays off until the project values are added to local.properties. The server middleware `server/appcheck.js` rejects requests without attestation.
### Play readiness
- targetSdk 36 (phone) / 35 (Wear OS). Release signing comes from a local keystore.properties (template provided). Added docs/PLAY_RELEASE_CHECKLIST.md and store-listing assets in docs/store/.
### Notes
- 33 new strings in all 13 languages, flagged for review. The ED cap and the helplines need expert verification (docs/SAFETY.md).

## 0.9.0 — 2026-11-01
### New
- **Personalization quiz (8 short questions, skippable):** experience, wake time, main meal, fasting traditions, foods you don't eat, regions, cycle. It builds a plan: 12:12 / 14:10 / 16:8 and an eating window around your main meal. New free protocols 12:12 and 14:10. Retake it in Settings → Personal plan. Existing users see it once.
- **"Why am I seeing this?"** on the plan card and break-fast ideas, computed on the device.
- **On-device adaptive suggestions:** after 3 fasts in a row well short of the target it suggests a gentler protocol; after 5 on target it suggests one step longer (never while pregnant/breastfeeding or in the menstrual/luteal phase). Change or snooze.
- **Food preferences and exclusions:** vegetarian, vegan, Jain, halal preferred, no pork, no beef, no alcohol, no egg; allergies (nuts, gluten, dairy, egg, seafood, soy, sesame). Applied to break-fast ideas, meal plans and suggestions, with "contains" labels in search. Tags are estimates (a disclaimer is shown).
- **My foods:** add your own dishes (any language or script, portion, kcal and macros, optional photo); edit, delete, favourite and log them. Quick-add learns what you log often. Included in the encrypted backup (photos are not).
- **Regions:** pick countries and states/regions; 147 regional dishes with cited nutrition are ranked first. Dish and region names are in English.
- **Positioning:** a new welcome screen with three original promise cards. The paywall says Ramadan features are always free. Regional pricing tiers are in code and docs (Play Console not set up).
- **Consult-your-doctor health check:** a required acknowledgement screen before the first fast, shown once to everyone (including existing users). An optional, private question asks about diabetes, pregnancy or breastfeeding, heart or kidney conditions, low blood pressure, eating disorder history, regular medication, or being under 18. If any apply, a gentle note suggests talking to a doctor. There is no risk score, nothing is blocked and no medical advice is given. Choosing pregnancy or breastfeeding also switches on the existing pregnancy mode. The same question appears in the quiz (now 8 steps). A persistent note sits in Settings → About, and a long-fast note shows on OMAD, on custom fasts of 20 h or more, and on any running fast past 24 h.
### Removed
- Health Connect menstruation import and the READ_MENSTRUATION permission. Cycle data is user-entered only.
### Notes
- All new strings are in 13 languages and are flagged for human review (docs/LOCALIZATION_REVIEW.md).

## 0.8.0 — 2026-11-01

### QA fixes (emulator pass on v0.7.1)
- **Streak mismatch fixed:** Today, Progress, badges and the share card now share one definition — consecutive days with a completed fast of 12 h or more. Today, Progress and the share card show the current streak; badges use the best streak, and Progress shows both. Unit-tested.
- 200% font / small screens: tab labels no longer break mid-word (label scale capped at 1.3×, single line). The Today two-up tiles stack vertically at large font sizes and on narrow screens.
- Backup: the 5:2 low-calorie days (`lowDays`) were not backed up, and set-valued prefs could not be restored. Both fixed.
- City names for prayer times are now localized in Arabic, Hindi, Tamil, Russian, Japanese and Chinese (they were Latin-only).
- Debug demo data now includes today (a completed fast, a meal and water), so screens and screenshots show real content.
- Fasting ring: fixed a colour seam at the start cap.

### New
- **Cycle-aware fasting (opt-in, on-device):** log a period start for today or any past date, see the average cycle length from your logs and an estimated next period (labelled an estimate), delete cycle data, and optionally import period starts from Health Connect (read-only, requested only when you tap Import). Gentler fast suggestions in the menstrual and luteal phases now show on the Timer as well as Today.
- **Cultural fasting days:** Navratri, Ekadashi, Lent and Great Lent (Orthodox), alongside Ramadan. Dates are computed on the device (Easter computus; lunar tithi from a truncated Meeus model), lunar dates are labelled approximate with "follow your local panchang", and each comes with respectful notes, food ideas and a disclaimer that the app gives no religious rulings. Strings are in all 13 languages.
- **Arabic form of address:** choose masculine or feminine. The feminine form covers 71 Arabic strings and works on API 26+.
- **UI:** the timer ring has a two-tone expressive sweep, phase markers at 12/16/18 h, and an animated metabolic-stage chip. Starting and ending a fast gives haptic feedback.
- Dish names display in English in every locale until a translator reviews them; UI strings stay in all 13 languages.

## 0.7.1 — 1 Nov 2026
- Localization & cultural review (see docs/LOCALIZATION_REVIEW.md).
- Removed 2,848 machine-translated dish names (many were wrong or offensive). Hand-checked local names kept.
- Hand-rewrote the v0.7 strings in es, pt-BR, fr, de, id, tr, ru, ja, zh-CN and hi. Gender-neutral wording in es/pt/fr.
- Diet rules: no pork/alcohol suggestions for Muslim-majority locales and no beef/pork for India; "contains pork/alcohol/beef" labels in search; no alcohol dishes auto-suggested anywhere; no halal claims.
- Meal plans skip heavy/treat dishes (cheeseburger, pizza, fries, desserts…).
- Ramadan notes mention Diyanet (tr) and Kemenag (id). Store listings: fasting-ruling disclaimer.

## 0.7.0 — 2026-11-01 (programs, stages, meal plans, backup, social, Wear)
- **Settings toggles fixed**: the whole row (label included) now toggles reminders, ongoing notification, Health Connect, cycle-aware fasting and pregnant/breastfeeding. Protocol and analyzer radio rows are selectable as a whole too.
- **Guided programs**: 7-day starter, 14-day steady 16:8, 30-day reset, each with a daily fast target that overrides the protocol while running, a progress strip and 14 offline daily lessons; a lesson tile on Today.
- **Fasting stages** card (Timer + Journey) with "You are about here", a careful general-information disclaimer and 4 cited sources (docs/PROGRAMS_STAGES.md).
- **Meal plans (Premium)**: a day of dishes from the user's cuisine, timed to the eating window (1–3 meals) and portioned to kcal/protein targets; shuffle and one-tap log.
- **Achievements**: 11 badges (first fast, 16 h, 18 h, 3/7/30-day streaks, 10 fasts, 10/50 meals, water goal, program finished).
- **Share & invite**: share card image (streak/fasts) via the share sheet; invite link with a code (Play install referrer). Private groups/challenges need a backend — design in docs/SOCIAL_BACKEND.md, not built.
- **Backup & export**: AES-256-GCM encrypted backup (PBKDF2-SHA256, 210k iterations) with de-duplicating restore; CSV export (meals + fasts zip). Gemini key, Premium flag and photos excluded (docs/BACKUP.md).
- **Wear OS** module: fasting tile and complication (ranged value + short text), state synced from the phone over the Data Layer (docs/WEAR.md).
- **Dish names**: 2,848 machine-translated names added (Argos Translate) so most dishes now show in ja, zh, ru, hi, fr, de, pt, in, ar, tr, es; list in docs/data/dish_names_machine_translated.tsv (needs native review). Tamil has no MT model: still 30/396 native names, English otherwise.
- 116 new strings in 13 locales: machine-translated with hand fixes; Tamil written by hand. All need native review.
- First-launch crash investigated: framework NPE (`ConfigurationController.updateLocaleListFromAppContext`) when the app is launched within ~1 s of install; reproduced 1/8 that way, 0/8 when launched 5 s after install. Happens before any app code runs; see README Known limitations.
- 7 new unit tests (5 app + 2 wear; 37 total).

## 0.6.0 — 2026-11-01 (SnapFast originals + UI polish)
- **Ramadan mode** (Auto / On / Off): suhoor-end and iftar times computed on device for 23 cities (sun-angle method per region, Umm al-Qura for the Gulf), live iftar/suhoor countdown ring, Ramadan foods first in iftar ideas. Auto uses the Umm al-Qura Hijri calendar.
- **"Does this break my fast?"** quick check: 24 common items with breaks / minimal / doesn't break; Ramadan rule (anything taken by mouth breaks the fast; medication → ask a scholar and doctor).
- **"Fits my fast" coach**: rule-based tips (max 2) previewed before saving a meal and shown after logging a meal or ending a fast; dismissible.
- **Break-fast ideas** from the cuisine database (light, protein-dense first; dates and laban first in Ramadan); tap to log.
- **Shared platter**: split one dish between 2–6 people; finer portion slider (0.1–3×).
- **Cycle-aware fasting** (opt-in): phase-based gentle suggestions, shorter fasts suggested in period/luteal phases, disclaimer; "pregnant or breastfeeding" switches fasting targets and the start button off.
- **Gemini cloud vision** (optional, bring your own key): photo → Gemini → matched to the dish DB for macros, falls back to on-device analysis on any error. No key is shipped or committed.
- **UI polish**: Plus Jakarta Sans (Noto Sans Arabic / Devanagari / Tamil for those languages), glowing animated fasting ring, chunkier macro rings, illustrated empty states, Material icons instead of emoji, paywall hero with a "Best value" badge, new fast-history card (14-day strip + duration pills).
- 91 new strings in all 13 locales (machine translated — needs native review). 9 new unit tests (30 total).

## 0.5.0 — 2026-11-01
- Regional food database: 396 typical-serving dishes across 13 launch-market cuisines (Gulf, US, UK, DE, FR, ES, BR, MX, TR, ID, North/South India, JP), bundled as `assets/dishes.json`.
- Values from USDA FNDDS / SR Legacy (public domain) and UK CoFID 2021 (OGL v3); every dish lists its source; recipe estimates and closest matches are flagged "≈". See docs/FOOD_DATA.md.
- Ramadan foods: dates, harees, thareed, luqaimat.
- Search: cuisine filter chips; default cuisine from device region/language, choice persisted.
- Photo: ML Kit labels also suggest dishes from the selected cuisine.
- Dish names in English + the cuisine's native language (fallback to English elsewhere); cuisine labels in all 13 locales (machine-translated).
- 5 new unit tests (21 total).

## 0.4.0 — 2026-11-01 (UI redesign + themes)
- New calm, body-positive look ("Sage & Clay" default palette): greeting header, bento tiles, a large spring-animated fasting ring, pill buttons with a light haptic tick, 28 dp tonal cards, bolder headline type.
- **Themes:** picker in Settings and as an onboarding step, with a live preview. Sage & Clay, Rose Quartz, Date & Sand, Material You (dynamic colour on Android 12+, falls back to Sage) are free; Dusk Indigo, Lavender Mist and Ocean Calm are Premium. Light and dark variants of every theme pass WCAG AA (see docs/THEMES.md). System / light / dark switch kept. Palette choice is stored in DataStore (`appearance`).
- **Gentle mode** (onboarding + Settings): hides calories, macros, weight and streak numbers and shows kind words instead.
- Onboarding is now 3 short steps (what would feel good + gentle mode → theme → profile/targets).
- Snap: full-bleed photo with the estimate in a bottom sheet; Timer: big ring, tonal "End fast" (no red), "ending early is okay" copy; Progress: tonal cards; Paywall: full-screen, "Not now" as visible as the main button, terms kept.
- Leftover hard-coded strings (macro field labels, 5:2 weekday chips, streak text) are now localized. 34 new strings in all 13 locales (machine translated — needs native review).
- M3 Expressive components are not in the Compose BOM in use (2024.10.01); spring motion and shapes are approximated by hand.

## 0.3.1 — 2026-11-01
- Bug fixes; full localization into 13 locales (en, ar, hi, es, pt-BR, fr, de, id, ja, tr, ru, zh-CN, ta — machine translated, needs native review) with an in-app language picker.
- Medical disclaimer, subscription terms on the paywall; R8 with resource shrinking and locale filters.

## 0.3.0 — 2026-11-01
- Barcode scanning (ML Kit) with Open Food Facts lookup; text food search; one-tap re-log of recent meals.
- Glance home-screen widget and optional ongoing timer notification (refreshed by WorkManager every 15 min).
- Health Connect: writes meals (nutrition) and weight, reads steps and weight (opt-in, permission-gated).
- Water log and weight log with trend chart; Premium weekly insights.
- Dark/light/system theme; Arabic (RTL) and Hindi strings; per-app language via locales_config; content descriptions.
- Release signing via keystore.properties (not committed). Room DB v3 with migration 2->3.
- Build: AGP 8.9.1, Gradle 8.11.1, compileSdk 36 (required by Health Connect 1.1.0); targetSdk unchanged.

## 0.2.0
- **Meal estimates:** mixed plates (up to 3 detected items), a portion slider (0.25×–3×), confidence levels (low, medium, high), suggested corrections (replace or add items), and manual value editing.
- **Cloud analyzer:** a pluggable `CloudNutritionAnalyzer`. The endpoint and key come from `local.properties` or env vars (`NUTRITION_API_URL`, `NUTRITION_API_KEY`), then BuildConfig. It falls back to the on-device analyzer when the cloud isn't configured or the call fails.
- **Manual fasting:** "Start fast now" and "End fast" buttons. A fast history is stored in Room (DB v2, migration 1→2).
- **Onboarding:** weight, height, age, sex, goal and activity level feed a Mifflin-St Jeor calculation that sets calorie, protein, carb and fat targets. The profile can be edited in Settings.
- **Play Billing:** monthly and yearly base plans, a 7-day trial offer (`trial-7d`), restore purchases, and a `PurchaseVerifier` hook (`VERIFY_URL`). A sample verification server is in `server/`.

## 0.1.0
- First MVP: photo logging, the fasting timer and protocols, the daily summary, charts, reminders, freemium with mock billing.

## v1.0.0 (2026-11-05)
Themes and gentle gamification (MASTER_PLAN Part A, v1.0).
- 10 persona themes drawn with Compose Canvas (original art, no holy imagery); auto from quiz, changeable in Settings → Theme art. Yom Kippur not themed.
- Persona hero on Today and Timer with stage words; moments for start, goal, early end ("that still counts"), repair, rest, seasonal intro; haptics map (no buzz during a fast).
- "This week" card replaces streak as hero; collection never shrinks; missed day pauses; 1 free weekly repair (never sold); rest days (cycle/sick/travel) count; old streak optional in Progress.
- Faith themes and gentle mode show no numbers or points. Garden on Progress; water glass; share card v2 (art only); widget static stage image.
- Calm visuals switch; Remove animations → static art; ambient motion runs one cycle only; TalkBack descriptions.
- English only (strings_v10.xml). APK growth ≈ +39 KB.
- Not done: Wear tile art, emulator screenshot suite (emulator would not boot on the box).
