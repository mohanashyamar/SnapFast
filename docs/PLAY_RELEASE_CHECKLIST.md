# Google Play closed-testing checklist — SnapFast 0.9.1

Drafted 1 Nov 2026 (Asia/Dubai). Requirements verified that day against the cited Google pages. Nothing here has been submitted: no account was created, nothing was paid or uploaded. Not legal advice.

## 1. Developer account (you)
- [ ] Create a Google Play developer account (personal or organization), pay the one-time registration fee and complete identity verification. https://support.google.com/googleplay/android-developer/answer/6112435
- [ ] **New personal accounts (created after 13 Nov 2023):** you must run a **closed test with at least 12 testers who stay opted in continuously for 14 days** before you can "Apply for production" from the Dashboard. Review usually takes up to 7 days. Organization accounts are exempt. https://support.google.com/googleplay/android-developer/answer/14151465
  - Testers who opt out and back in restart their 14 days. Plan for 15+ testers so drop-outs do not reset you.
  - Internal testing (up to 100 testers, instant) is optional but recommended first.

## 2. Target API level (done in code)
- From 31 Aug 2026, new apps and updates must target **API 36** (Android 16); Wear OS apps must target **API 35**. https://support.google.com/googleplay/android-developer/answer/11926878 · https://developer.android.com/google/play/requirements/target-sdk
- [x] `app` targetSdk = 36, `wear` targetSdk = 35 (0.9.1).

## 3. Signing — Play App Signing with an upload key (code done, keys stay local)
https://support.google.com/googleplay/android-developer/answer/9842756 · https://developer.android.com/studio/publish/app-signing
- [x] `app/build.gradle.kts` reads `keystore.properties` (storeFile, storePassword, keyAlias, keyPassword). That file, `*.jks`, `*.keystore`, `*.p12`, `*.pem`, `local.properties` and `google-services.json` are in `.gitignore` and are left out of the zip.
- [x] `keystore.properties.example` shows the format, with placeholder values only.
- [ ] Keep the upload keystore (`/home/box/snapfast-keys/release.jks` on the build box) backed up somewhere safe and offline. If you lose it, you can ask Google to reset the upload key; the app-signing key is kept by Google.
- [ ] Upload `app/build/outputs/bundle/release/app-release.aab` (also in `dist/0.9.1/`) to a **Closed testing** track. Accept Play App Signing (the default for new apps).
- [ ] Copy the **app-signing key SHA-256** from Play Console → Setup → App signing. You need it for Firebase (step 9).

## 4. Data safety form (draft answers: docs/DATA_SAFETY.md)
https://support.google.com/googleplay/android-developer/answer/10787469
- Does the app collect or share user data? **Yes**, but only optional and limited data:
  - Device or other IDs (Firebase anonymous ID + App Check). Only once Firebase is configured. Purpose: app functionality, fraud prevention/security. Not shared.
  - Photos. When the user analyzes a meal photo online (Grok via SnapFast by default; Gemini only if selected). Not stored by SnapFast. User-initiated.
  - Purchase history is handled by Google Play.
- Everything else (fasts, meals, weight, cycle, health answers, food preferences, the ED answer) stays **on the device**, so it is **not "collected"**.
- Encrypted in transit: **Yes**. Users can request deletion: **Yes**, in the app via Settings → delete all data. There is no account.
- Privacy policy URL: **required**. Host `docs/PRIVACY_POLICY.md` at a public URL (blocker: not hosted yet).

## 5. Content rating (IARC questionnaire)
https://support.google.com/googleplay/android-developer/answer/9898843
- Category: **Reference, News or Educational / Utility** (choose "Health & fitness"-type utility). Draft answers:
  - violence, sexual content, profanity, drugs, gambling: **No**
  - user-generated content shared with other users / chat: **No**
  - digital purchases: **Yes** (subscription)
  - shares location: **No**
- Expected result: Everyone / PEGI 3 (final rating is set by IARC).
- Target audience: **18+ only.** Fasting guidance is not suitable for under-18s, and the app warns about this.

## 6. Health apps declaration
https://support.google.com/googleplay/android-developer/answer/14738291 · https://developer.android.com/health-and-fitness/health-connect/publish
Every app, closed tests included, must complete this under Policy → App content → Health apps. Declare:
- [ ] **Nutrition and weight management** (meal logging, fasting timer, weight).
- [ ] **Period tracking** (on-device cycle-aware fasting notes).
- [ ] Health Connect data types and why each is needed:
  - READ_STEPS: activity on the Progress screen
  - READ_WEIGHT and WRITE_WEIGHT: weight sync
  - WRITE_NUTRITION: logged meals
  - Each is requested only when the user turns on sync.
- Not a medical device; no diagnosis. The doctor warnings are kept on every fasting screen.
- Also complete: Ads (**No ads**), App access (no login needed; Premium can be tested with a license tester), Government apps (No), Financial features (None), and the News declaration (No).

## 7. Subscriptions (when real prices are set)
- [ ] Create the subscription product `snapfast_premium` with base plans `monthly` and `yearly` and a 7-day free-trial offer, using the regional prices in docs/PRICING.md. Debug builds show test prices only.
- [ ] Add license testers (Setup → License testing) so testers are never charged.
- The in-app "Manage or cancel" link uses `https://play.google.com/store/account/subscriptions?sku=…&package=com.snapfast.app`. https://developer.android.com/google/play/billing/subscriptions#deep-link

## 8. Store listing (draft, English)
https://support.google.com/googleplay/android-developer/answer/9866151
- **App name (≤30):** SnapFast: Fasting & Meal Snap
- **Short description (≤80):** Gentle fasting timer, Ramadan times and meal photos. Free core, no account.
- **Full description (≤4000):**
  > SnapFast is a calm intermittent-fasting companion built around how you actually eat.
  >
  > • Fasting timer with 12:12 to 18:6 plans, plus gentle stage notes
  > • Ramadan, Lent and other observance times, free forever
  > • Snap a meal photo for an estimate. The photo is sent to Grok through SnapFast for that request and is not kept in the app
  > • Food preferences: vegetarian, halal, Jain, allergies and regional dishes
  > • Cycle-aware and health-aware notes that remind you to check with your doctor
  > • Gentle support mode: hides numbers and keeps fasts short, for anyone who finds food hard
  > • 13 languages, light and dark themes, Wear OS tile
  >
  > Your meal log stays on your phone. A meal photo leaves the phone only after you agree to an estimate. There are no ads. Premium is optional and the price is shown before you buy. You get a 7-day trial with a reminder 2 days before it ends, and you can cancel in one tap.
  >
  > SnapFast is not medical advice. Talk to your doctor before fasting, especially if you are pregnant, breastfeeding, under 18, take medicine or have a health condition.
- Category: **Health & Fitness**. Contact email: (yours). Privacy policy URL: (hosted URL).

## 9. Graphics (sizes per the Play help page above)
| Asset | Requirement | File |
|---|---|---|
| App icon | 512×512, 32-bit PNG with alpha, ≤1 MB | `docs/store/icon-512.png` |
| Feature graphic | 1024×500, JPEG or 24-bit PNG (no alpha) | `docs/store/feature-1024x500.png` |
| Phone screenshots | 2–8, JPEG or 24-bit PNG, 320–3840 px, long side ≤2× short side; 4+ at ≥1080 px recommended | `docs/store/phone-*.png` (1080×1920) |
| Wear OS screenshots | 1:1, if you list the watch app | from `docs/screenshots/wear-*` |

## 10. Firebase App Check + anonymous sign-in (you; no cloud resources were created)
1. Create a Firebase project. Add an Android app with package `com.snapfast.app`, and add the SHA-256 of both the upload key and the Play app-signing key.
2. App Check: register the app with the **Play Integrity** provider. Link the Google Cloud project in Play Console → App integrity.
3. Authentication: enable the **Anonymous** provider.
4. Put `FIREBASE_APP_ID`, `FIREBASE_API_KEY` and `FIREBASE_PROJECT_ID` in `local.properties` (never commit them). Then rebuild. With these blank, Firebase stays off.
5. Debug builds print an App Check debug token in logcat. Add it under App Check → Manage debug tokens.
6. Staging server: use `server/appcheck.js` with `firebase-admin` (`appCheck().verifyToken`, `auth().verifyIdToken`). Requests without valid tokens get a 401 (tested in `server/appcheck.test.js`). That helper is not connected to the vision Worker. See section 12. Do not turn on `APP_CHECK_MODE=enforce` and describe it as Play Integrity verification.

## 11. Before you invite testers
- [ ] Clinician to confirm the gentle-mode fast cap (placeholder: 14 h; see docs/SAFETY.md).
- [ ] Native speakers to review the 33 new strings (docs/LOCALIZATION_REVIEW.md).
- [ ] Verify the helpline numbers.
- [ ] Legal review (deferred by you).
- [ ] Create the closed-testing track, add ≥12 testers (Google Group or email list), and share the opt-in link. Keep them opted in for 14 straight days.

## 12. Meal vision proxy (not deployed)
The Worker in `proxy/vision/` is production-shaped and is not live. No hostname was created from this repo. Follow `proxy/vision/README.md`. Do not ship a release that still shows "analysis isn't available" unless that is the intended store build.

- [ ] `npx wrangler login` on the Cloudflare account that should own the Worker.
- [ ] `npx wrangler kv namespace create SNAPFAST_VISION_QUOTA`, then set `env.production.kv_namespaces` binding `QUOTA_KV` to the printed id.
- [ ] `npx wrangler secret put XAI_API_KEY --env production`. Do not put this value in the Android project.
- [ ] Confirm `GROK_MODEL` is `grok-4.3` (or change it to `grok-4.7` if that model is enabled for the account). Leave `XAI_ZDR` at `false` until the xAI team enables zero data retention.
- [ ] `npm run deploy` from `proxy/vision` (`wrangler deploy --env production`). Copy the hostname Wrangler prints.
- [ ] `curl -sS "https://<that-hostname>/health?ready=1"` shows `"ready": true`. `app_check_verified` will still be false.
- [ ] Set `NUTRITION_API_URL` to `https://<that-hostname>` for the release build. Leave `NUTRITION_API_KEY` unset. The release build clears it anyway. A blank URL fails closed: the app says analysis is unavailable and does not invent a meal.
- [ ] **App Check is not verified.** Firebase is still unset (section 10: no cloud resources were created). `APP_CHECK_MODE=staged` is the correct production setting until then: the Worker does not require a token and does not check Play Integrity. `server/appcheck.js` is the intended verifier and is not wired to the Worker. `APP_CHECK_MODE=enforce` only checks that a header is present. Do not tell Play that App Check is on.
