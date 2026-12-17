# SnapFast: AI photo meal tracker for intermittent fasting (MVP)

Kotlin · Jetpack Compose · Material 3 · Room · WorkManager · Google Play Billing · ML Kit (on-device)
`applicationId com.snapfast.app` · minSdk 26 · target/compileSdk 35 · version 1.3.0 (see CHANGELOG.md)

## Features
| Area | What it does |
|---|---|
| Snap a meal | Uses the system camera through the `TakePicture` contract, so the app needs no CAMERA permission. The photo is saved to app-private storage. A `MealAnalyzer` produces a name, kcal and P/C/F, which you can edit before saving. The app shows whether the meal is **inside the eating window** and **fits today's calorie target**. |
| Analyzer | Meal photos are analyzed online. The default is Grok, via the SnapFast vision proxy (`NUTRITION_API_URL`). The xAI key stays on the server. Gemini is an optional alternate. A photo that is not food is rejected. The app does not invent a Mixed meal. Barcode scanning still uses on-device ML Kit. See `docs/AI_VISION.md`. |
| Fasting | Protocols 16:8, 18:6, OMAD (23:1), 5:2 (pick the low days, 500 kcal target) and Custom (12–23 h fast, Premium). You set when the eating window opens. The live ring timer shows the countdown to the next phase change. |
| Today | Window status and countdown, remaining kcal and macros, streak, today's meals with a delete button. |
| Streak | Consecutive days with at least 1 meal, all meals inside the window, and calories at or under the target. |
| Progress | A 7-day calorie bar chart with a target line, drawn with Compose Canvas. Premium adds 30-day macro lines and window adherence. |
| Reminders | Optional WorkManager notification at the next window open or close. It reschedules itself and asks for POST_NOTIFICATIONS on Android 13+. |
| Freemium | Free: 3 successful food scans per day and the standard protocols. A reject or a failed request does not use a scan. Premium: unlimited scans, advanced analytics, custom plans. Ramadan features stay free. |
| Billing | `BillingManager` wraps Play Billing 7 (subscription id `snapfast_premium`). In **mock mode** (debug builds, `BuildConfig.MOCK_BILLING`), Subscribe flips Premium locally, and Settings has a mock-premium switch. |
| Privacy | Local-only data, no account, no analytics, `allowBackup=false`, and a "Delete all my data" button. Draft policy: `docs/PRIVACY_POLICY.md`. |

## Project layout
```
snapfast/
├─ app/src/main/java/com/snapfast/app/
│  ├─ SnapFastApp.kt          # manual DI container
│  ├─ MainActivity.kt         # nav scaffold (Today/Snap/Timer/Progress/Settings) + paywall
│  ├─ ai/MealAnalyzer.kt      # MealEstimate, FoodDb, Gemini alternate
│  ├─ ai/VisionMeal.kt       # Grok proxy client and JSON contract
│  ├─ data/Data.kt            # Room entity/DAO/DB + SettingsStore (SharedPreferences)
│  ├─ domain/Fasting.kt       # protocols, window/phase math, streak
│  ├─ billing/Billing.kt      # Play Billing wrapper + mock
│  ├─ reminders/Reminders.kt  # WorkManager worker + notifications
│  └─ ui/                     # MainViewModel, Screens.kt, theme/
├─ app/src/main/res/          # adaptive vector launcher icon, FileProvider paths
├─ app/src/test/...           # FastingEngine unit tests
├─ docs/PRIVACY_POLICY.md
└─ dist/SnapFast-0.1.0-debug.apk
```

## Optional configuration (local.properties, never committed)
```properties
NUTRITION_API_URL=https://your-vision-proxy.example.com      # SnapFast vision proxy (see proxy/vision/README.md)
NUTRITION_API_KEY=...                                        # optional dev header X-SnapFast-Key, never an xAI key
VERIFY_URL=https://your-backend.example.com/verify           # purchase verification (see server/README.md)
```
Values are compiled into BuildConfig. Anything in an APK can be extracted, so use a key that only works against your own proxy, not a third-party master key.

Staging (side-by-side package `com.snapfast.app.staging`, Firebase project `snapfast-staging`, App Distribution) is separate from production. Keys and the steps are in [docs/STAGING_AND_DISTRIBUTION.md](docs/STAGING_AND_DISTRIBUTION.md). `./gradlew assembleStaging` does not need Firebase credentials.

## Build and run
Requirements: JDK 17 and the Android SDK (platform 35, build-tools 35). Android Studio Ladybug or newer works.
```bash
echo "sdk.dir=/path/to/Android/sdk" > local.properties   # or set ANDROID_HOME
./gradlew assembleDebug          # → app/build/outputs/apk/debug/app-debug.apk
./gradlew testDebugUnitTest      # unit tests
adb install -r app/build/outputs/apk/debug/app-debug.apk
```
Or open the folder in Android Studio and press Run. The emulator camera works with the virtual scene.

Release build: create a keystore and add a `signingConfigs` block (not included), then run `./gradlew bundleRelease`. Release builds set `MOCK_BILLING=false`.

## Known limitations
- Online meal estimates are approximate. If the photo is not food, or the phone is offline, the app shows an error instead of invented macros.
- The vision proxy is deployed at `https://snapfast-vision.snapfast-mohanashyam.workers.dev`. Production fails closed until App Check and Auth tokens verify and the quota Durable Object is bound. Zero-data retention stays off until the xAI account enables it. This repo does not bake that URL in. Set `NUTRITION_API_URL` for a release build, and redeploy the Worker from `proxy/vision` after setting `FIREBASE_PROJECT_ID` and `FIREBASE_PROJECT_NUMBER`. Release builds do not embed the xAI key, a Gemini key, or the dev proxy header.
- The eating window follows the chosen protocol. The app also has a start and end control for the current fast.
- Real billing has not been tested. It needs a Play Console app and subscription product, and there is no server-side receipt verification.
- There is no ad SDK. Onboarding, a local backup, and optional account sign-in (off until Firebase is configured) are in the v1.3 app. English is the supported UI language.
- The debug APK is about 64 MB, mostly because of the bundled ML Kit model and the unminified debug build. A release AAB with R8 will be much smaller. Switching to the unbundled `play-services-mlkit-image-labeling` would shrink it further.

## Next steps: monetization
1. In Play Console, go to **Monetize → Subscriptions** and create `snapfast_premium` with base plans (for example monthly and yearly, with an optional free-trial offer). Set your own prices.
2. Add server-side purchase verification (Play Developer API plus Real-time Developer Notifications) before relying on it for entitlements.
3. Possible upsells: more scans, a real nutrition API (premium only, with disclosure), custom plans, CSV export.
4. If you add ads, integrate AdMob for the free tier only, add a UMP consent flow, and update the privacy policy and Data safety form.

## Next steps: Play publishing
1. Create a developer account and app. Upload a signed **AAB** using Play App Signing.
2. **Store listing:** title, short and full description, 512 px icon, 1024×500 feature graphic, phone screenshots. Avoid medical claims, and add a "not medical advice" note.
3. **Data safety:** declare the on-device photos and meal data (not collected or shared if they never leave the device), purchase history through Play Billing, and anything ML Kit or other SDKs collect (check each SDK's data-safety guidance).
4. **Privacy policy URL:** host `docs/PRIVACY_POLICY.md` after filling in the placeholders and getting a legal review.
5. Content rating questionnaire, target audience (adults; fasting apps can face health-policy scrutiny), and the Health apps declaration if Play asks for it.
6. Run an internal or closed test first. New personal developer accounts must run a closed test with testers before production; check the current Play requirements.

## v0.3 additions
- **Add food tabs:** Photo, Barcode (ML Kit + Open Food Facts, crowd-sourced data — verify labels), Search, Recent (one-tap re-log).
- **Widget & notification:** add the SnapFast widget from the launcher. Widgets cannot tick every second; it refreshes on app changes and every ~15 min. The ongoing notification uses a system chronometer countdown.
- **Health Connect:** Settings/Progress → enable sync. Requires the Health Connect app (built in on Android 14+). Untested against real Health Connect data on the emulator.
- **Water / weight / insights:** in Progress. Weekly insights are Premium.
- **Languages:** English, Arabic (RTL), Hindi. Translations are machine-drafted and need native review; some dynamic strings (insight tips, food names, some units) are still English.

### Release signing
Create `keystore.properties` in the project root (git-ignored):
```
storeFile=/abs/path/release.jks
storePassword=...
keyAlias=...
keyPassword=...
```
Generate a key with `keytool -genkey -v -keystore release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias snapfast`, then `./gradlew bundleRelease`. No keystore is committed; without the file, release builds are unsigned.

### Screenshots
`docs/screenshots/v0.3-*.png` — 1080x2160, captured on the emulator with **demo data** (Settings → Debug: load demo data).

## v0.4 redesign and themes
- Design research with sources: `docs/DESIGN_TRENDS.md`; theme contrast table: `docs/THEMES.md`.
- Screenshots: `docs/screenshots/v0.4-{light,dark,arabic}-*.png` and `docs/screenshots/v0.4-theme-<theme>-{light,dark}[-settings].png`.
- Shared UI components live in `ui/Design.kt` (FastingRing, BentoTile, PillButton, ThemePicker, GentleSwitch); palettes in `ui/theme/Theme.kt`; appearance (palette + gentle mode) persisted with DataStore in `data/Appearance.kt`. Other settings still use SharedPreferences.

## v0.5 — regional dishes
396 dishes in 13 cuisines with sourced macros (USDA FDC, UK CoFID). Search has cuisine chips defaulting to your region. Details and licences: [docs/FOOD_DATA.md](docs/FOOD_DATA.md).

## v0.6 — SnapFast originals and polish
Ramadan mode, "does this break my fast?", the "fits my fast" coach, break-fast ideas, shared platters, cycle-aware fasting and optional Gemini vision. Details: docs/RAMADAN.md, docs/GEMINI.md, docs/FONTS.md. Screenshots: docs/screenshots/v0.6-*.

## v0.7 — programs, stages, meal plans, backup, social, Wear
- Journey screen (Today → "Plans, lessons & badges", or Progress): guided 7/14/30-day programs with daily lessons, fasting stages with sources, Premium meal plans, achievements, share card and invite link. See docs/PROGRAMS_STAGES.md and docs/SOCIAL_BACKEND.md.
- Settings → Backup & export: encrypted backup/restore and CSV export (docs/BACKUP.md).
- `:wear` module: tile and complication (docs/WEAR.md). Build with `./gradlew :wear:assembleRelease`.
- Known limitation: Android 14 can crash in framework code (`ConfigurationController.updateLocaleListFromAppContext`, before `Application.onCreate`) if the app is launched within about a second of install/update (seen 1 in 8 with `adb install` + immediate `am start`; 0 in 8 with a 5 s gap). It does not involve app code; a normal relaunch works.
- Group challenges are not built (need a backend). Wear Data Layer sync was not tested end-to-end (no paired phone+watch emulators); the tile was tested on a Wear OS 4 emulator with injected state.
