# SnapFast: handover for Lovable (and any new builder)

Written 2 Nov 2026 (Asia/Dubai) by the previous builder. Read this file first, then `docs/MASTER_PLAN.md`.

## 0. Read this before writing any code
1. **SnapFast is a native Android app**, written in Kotlin and Jetpack Compose (folders `app/` and `wear/`). Lovable builds web apps (React, Vite, Tailwind and Supabase). **Do not rewrite, convert or delete the Android code.** Do not move files in `app/`, `wear/`, `gradle/` or the Gradle files.
2. Where Lovable fits best:
   - **Task A (recommended): the public website** in `website/`: landing page, privacy policy, terms and contact. It is needed for the Google Play listing. See section 4.
   - **Task B (optional): a web prototype or PWA** of the app screens, to show testers and investors. Put it in a new folder, `web-prototype/`, and keep it separate from the Android app. See section 5.
3. The Android features in the v1.0 plan (themes and animations) must be built in Kotlin/Compose, in `app/`. If Lovable cannot edit Kotlin, leave them for later, as planned (section 6).
4. **Never commit secrets:** `keystore.properties`, `local.properties`, `*.jks`, `*.keystore`, `*.p12`, `*.pem` or `google-services.json`. They are in `.gitignore`. Keep it that way.

## 1. What SnapFast is
- An intermittent-fasting and photo meal-tracking app for Android (with a Wear OS companion).
- **Audience:** mostly women who fast for faith, culture or health. Markets: the Gulf (UAE, Saudi Arabia), India and other countries.
- **Positioning:** "a calm fasting companion for women who fast for faith, culture or health" (`docs/POSITIONING.md`).
- **Tech:** Kotlin, Compose (Material 3 Expressive), Room, WorkManager, Play Billing, ML Kit, Gemini (optional), Health Connect (no menstruation import), Firebase App Check (code in place, not configured).
- **Language:** English only for now. The translation files stay in the repo but are switched off. The language picker is hidden, and dish names are English.

## 2. Rules from the owner (must follow)
1. **Original work only:** never copy another app's code, design, wording, icons or screens.
2. **Culturally and religiously respectful:**
   - no deity or holy imagery (no Kaaba, mosques, Qur'an script, gods, Om, swastika or crosses)
   - no points or levels for worship
   - no religious rulings
   - follow the diet exclusions (halal, no pork, beef or alcohol, veg, vegan, Jain)
3. **Health safety:**
   - Always tell users with an existing condition (diabetes, pregnancy or breastfeeding, heart or kidney problems, low blood pressure, medications, an eating-disorder history, under 18) to consult their doctor.
   - No risk scores and no medical advice.
   - Gentle mode (eating-disorder safeguard) hides all numbers.
4. **Data:** only add dishes whose nutrition has a cited source (`docs/data/regional_dishes_research.csv`). Never make up numbers.
5. **Cost:** keep it free or as cheap as possible. Host the website on Firebase Hosting (free tier). No paid tools without the owner's OK.
6. **Pricing:** Ramadan features are always free, with regional pricing (`docs/PRICING.md`). Show the price clearly, send a trial-end reminder, and offer one-tap cancel.
7. **Privacy:** private by default, with no ad SDKs or data brokers and no public leaderboards.
8. **Screenshots:** whenever the UI changes, share screenshots with the owner.
9. **Approval:** nothing is published, paid or sent without the owner's explicit approval.

## 3. Current status (what is built)
| Version | Status | Highlights |
|---|---|---|
| v0.1–v0.7.1 | done, tagged | timer, photo meal log, Ramadan mode, programs, share cards, Wear tile, backup, 7 colour palettes in light and dark |
| v0.8.0 | done, tagged | QA fixes, cycle-aware fasting (user-entered), Navratri/Ekadashi/Lent days, Arabic address option |
| v0.9.0 | done, tagged | personalization quiz, food preferences and exclusions, My foods, region/state dishes, regional pricing config, consult-your-doctor health check |
| v0.9.1 | done, tagged (branch `main`) | price shown up front, trial reminder, Manage/cancel, eating-disorder gentle mode, "What leaves your phone" screen, App Check groundwork, Play beta checklist, store graphics |
| v1.0 | **unfinished**, branch `v1.0-wip` | started: `domain/V10.kt`, `ui/art/` (persona art), Data/Backup/ViewModel changes. Not tested, not built |

The details are in `CHANGELOG.md`. Screenshots are in `docs/screenshots/`, and store graphics in `docs/store/`.

### Build and test (Android)
```
./gradlew :app:testDebugUnitTest :app:lintDebug :app:assembleDebug
./gradlew :app:bundleRelease :wear:bundleRelease   # needs local keystore.properties (see keystore.properties.example)
```
You need JDK 17 and the Android SDK (compile and target SDK 36). The last good test run passed 57 app unit tests.

## 4. Task A: website (`website/`) for Lovable
Goal: a launch-ready, English-only site for the domain **snapfastapp.com** (not bought yet; owner's choice: Hostinger, 3 years), hosted on **Firebase Hosting (free)**.
1. Use the existing content in `website/index.html`, `about.html`, `privacy.html`, `terms.html` and `contact.html`, plus `docs/PRIVACY_POLICY.md`. Keep the wording accurate to what the app does. Don't add claims.
2. **Pages:**
   - Home: hero, the 3 differentiators from `docs/POSITIONING.md`, screenshots from `docs/store/phone-1..6.png`, and a "Join the beta" email sign-up (name and email only)
   - Privacy policy
   - Terms
   - Contact
   - Delete my data instructions (required by Google Play)
3. **Design:** calm, premium and feminine, matching the app's palettes (Rose, Lavender, Sage, Date & Sand; see `docs/THEMES.md`). Mobile first. Meet WCAG AA contrast. No religious imagery.
4. English only for now. Keep the other language folders untouched for later.
5. The site must be static (or a Vite static build) so it deploys to Firebase Hosting. Add `firebase.json` with a public folder. **Do not deploy.** The owner approves the deployment.
6. **Acceptance:**
   - The privacy policy URL works.
   - The pages load on mobile.
   - Lighthouse scores are 90 or higher for Accessibility and SEO.
   - No tracking scripts.
   - The beta form stores nothing until a backend is chosen (or use a free, owner-approved form service).

## 5. Task B (optional): web prototype in `web-prototype/`
Only if the owner asks. This is a clickable demo of the main screens (Today, Timer, Add meal, Progress, Settings, Onboarding quiz, Health check). Use the same rules (section 2), English only, with mock data clearly labelled as demo data. Don't call real AI APIs, and don't collect health data.

## 6. Next Android work, in this order (no deviation)
Full detail, acceptance criteria and tests are in `docs/MASTER_PLAN.md`, Part B.
1. **Finish v1.0: themes and gentle gamification** (start from branch `v1.0-wip`).
   - **Persona themes** (A3), picked from the quiz and changeable in Settings → Appearance. They work on top of the 7 colour palettes.
     | Persona | Theme |
     |---|---|
     | Plant-based | seed → flower, and each fast adds a leaf to a garden on Progress |
     | Vegetarian | herb pot |
     | Jain | abstract sun-arc or ripple |
     | Keto | mountain path |
     | Ramadan | lantern glow, crescent fill |
     | Navratri/Ekadashi | diya flame, abstract pattern |
     | Lent | light or olive branch |
     | Yom Kippur | NOT themed |
     | Health | rising bubbles |
     | PCOS | tide |
     | Beginner | sunrise |
     | Water (everyone) | glass wave |
   - **Every moment in A4:** fast start, stage change, goal reached, early break ("that still counts"), water log, scan, pause, repair, seasonal, widget, Wear tile, notifications (no guilt words) and share card.
   - **Rules (A5):**
     - the collection count never goes down, and a missed day pauses rather than resets
     - 1 free repair a week, never sold
     - rest days count
     - seasonal sets are earned only during the season, with no countdown timers
     - no points for faith fasts
     - private by default
   - **Accessibility (A6):**
     - static images when Remove animations is on, and a "Calm visuals" switch
     - TalkBack descriptions and 200% font support
     - progress never shown by colour alone
   - **Tech (A2):** Compose Canvas first, AnimatedVectorDrawable for icons, Lottie only as a last resort (no masks).
   - **Budget:** APK growth of 1.5 MB or less.
   - **Gentle mode:** shows no numbers in any theme.
   - Also redo the v0.9.1 screenshots `settings-premium`, `privacy` and `welcome2`. Don't tap "Manage" during the screenshot run.
   - **Done when:** the tests in the v1.0 section pass, the release builds work, light and dark screenshots of every theme and moment are taken, and v1.0.0 is tagged.
2. **v1.1, faith and household:**
   - qada tracker
   - household iftar/suhoor planner
   - Ramadan plate hints (IDF-DAR guidance)
   - pre-Ramadan health check (talk to your doctor, no score)
   - Navratri/Ekadashi vrat filter
   - Lent filter
   - post-Eid 2-week plan
   - season summary card
3. **v1.1 AI (Part D):**
   - meal chat after a scan
   - scan clarifier
   - pantry → iftar/suhoor ideas
   - weekly kind reflection
   - Use the paid Gemini tier only for user photos and chats, send through Firebase AI Logic with App Check, and enforce quotas server-side. Free users get 3 a day and Ramadan hints stay free.
   - Gentle mode gets no numbers.
   - Text inside images is treated as data.
   - Every AI message has a Report button.
4. **v1.2:** water and sleep nudges, leftovers, English voice logging (on-device), Lite mode, menu and label helper.
5. **v1.3:** PCOS information card (doctor review), private family sharing.

**Never build:** public leaderboards, points for worship, holy imagery, religious rulings, diabetes risk scores, fertility predictions, extreme fasting challenges, calorie "limit exceeded" alerts, ad SDKs, an open community feed, a medical chatbot, or copied artwork.

## 7. Launch blockers (owner actions, not code)
1. A Google Play developer account ($25 one-time). New personal accounts need a closed test with at least 12 testers for 14 days.
2. Real Play subscription `snapfast_premium` (monthly and yearly, 7-day trial), regional prices, and license testers.
3. A hosted privacy policy URL (Task A), then the Data Safety form, content rating and health apps declaration (drafts in `docs/PLAY_RELEASE_CHECKLIST.md` and `docs/DATA_SAFETY.md`).
4. A Firebase project, with its values in `local.properties` (checklist section 10). Back up the release keystore offline.
5. Expert reviews:
   - a clinician for gentle mode (the 14 h cap is a placeholder)
   - helpline numbers (none yet for AE, SA, IN, ID, TR, BR)
   - a dietitian for the diet tags
   - faith reviewers for the themes
6. Translators later (English-only launch). The legal review is deferred by the owner.

## 8. Key files
| File | What |
|---|---|
| `docs/MASTER_PLAN.md` | full plan: animations, releases, AI, sources |
| `docs/ROADMAP.md`, `CHANGELOG.md` | history and roadmap |
| `docs/PLAY_RELEASE_CHECKLIST.md` | Google Play steps and draft answers |
| `docs/POSITIONING.md`, `docs/PRICING.md`, `docs/data/pricing_tiers.csv` | positioning and pricing |
| `docs/SAFETY.md`, `docs/DATA_SAFETY.md`, `docs/PRIVACY_POLICY.md` | safety and privacy |
| `docs/THEMES.md`, `docs/DESIGN_TRENDS.md`, `docs/FONTS.md` | design system |
| `docs/FOOD_DATA.md`, `docs/data/regional_dishes_research.csv` | sourced dishes |
| `docs/RAMADAN.md`, `docs/LOCALIZATION_REVIEW.md` | Ramadan and translation notes |
| `server/` | App Check verification server (Node) |
| `website/` | static website (Task A) |
| `marketing/` | store listing drafts (English, Arabic) and free outreach ideas; outreach waits until launch-ready |

## 9. Workflow for every change
1. Work on a new branch. Never force-push `main`.
2. Keep commits small with clear messages. Update `CHANGELOG.md`.
3. Run the tests (Android) or the build (web) before committing.
4. Take light and dark screenshots of any changed screen and share them with the owner.
5. Don't publish, deploy, pay or send anything without the owner's explicit approval.
