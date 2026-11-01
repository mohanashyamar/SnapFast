# Changelog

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
