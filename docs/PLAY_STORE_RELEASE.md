# SnapFast v1.3.0: Google Play release pack (DRAFT, verify in Play Console)
Build: versionCode 17 / 1.3.0, targetSdk 36, minSdk 26. R8 and resource shrinking are on. Signed with the upload key in /home/box/snapfast-keys (never commit it).
- AAB: 42.8 MB, the file to upload to Play. Play splits it per device, so the download is much smaller than the universal APK.
- Universal APK: 73.7 MB, for sideload testing only. Most of the size is the ML Kit native libraries for 4 CPU types.

## Store listing (English)
**App name:** SnapFast: Meal & Fasting Journal
**Short description (80 max):** Snap your meals, time your fasts and grow a calm, gentle eating habit.
**Full description:**
SnapFast is a calm, simple journal for your meals and fasting windows.

• Snap a meal: take a photo and get an estimated calorie and nutrient breakdown you can adjust.
• Time your fast: a clear sky-themed timer with gentle reminders.
• Learn as you go: plain-language notes about what may happen during a fast.
• Grow a garden: small, kind rewards for showing up, with no guilt and no streak shaming.
• Respects your traditions: fasting modes for many faiths and cultures, without points or competition.
• Private by default: works without an account and keeps your data on your phone. An optional sign-in backs up your data with encryption only you can unlock.

SnapFast is a general wellness tool, not a medical device, and does not diagnose, treat or prevent any condition. Values are estimates. Talk to a doctor before fasting or changing your diet, especially if you are pregnant or breastfeeding, have diabetes or another condition, take medication, or have a history of eating disorders.

**Category:** Health & Fitness. **Tags:** fasting, food journal, nutrition. **Contact email:** [to fill]. **Privacy policy URL:** https://snapfastapp.com/privacy (host docs/privacy-policy.md after lawyer review).

## Graphics
- App icon 512×512: docs/store/icon-512.png
- Feature graphic 1024×500 (original design): docs/store/feature_graphic_1024x500.png
- Phone screenshots 1080×1920 (Roborazzi): docs/store/phone/1_welcome.png … 6_fast_done.png
  - Note: in 4_meal.png the macro rings show 0 g in the test render; re-check or replace with a real-device capture.

## Content rating (IARC questionnaire): suggested answers
- Violence, sexual content, profanity, drugs, gambling: **No**.
- User-generated content shared with others / user chat: **No**.
- Shares location: **No**. Digital purchases: **Yes** (optional subscription).
- Expected rating: Everyone / PEGI 3. Set the **target audience to 18+** because of the fasting and diet content.

## Data safety form (matches the current code)
- **Collected?** Yes, but only when the user signs in or turns on optional features. Data is encrypted in transit. Users can request deletion (in-app and web link).
- **Personal info, email address:** collected when signed in. Purpose: account management. Not shared. Optional.
- **Personal info, user IDs (Firebase UID):** collected. Purpose: account management, security and fraud prevention. Not shared.
- **App info, other app content (encrypted backup blob):** collected only if the user backs up. Purpose: app functionality. End-to-end encrypted. Optional.
- **Photos:** not collected by default (analysed on-device). If an online analyser is enabled, declare it as "collected, processed ephemerally, optional".
- **Health & fitness:** stays on the device, so not collected. Health Connect access is optional; complete the Health Connect declaration in Console.
- **Purchase history:** handled by Google Play.
- **Not collected:** location, contacts, crash logs, analytics, ads ID.
- **Sold:** No. **Ads:** No.

## Permissions audit (from the release APK)
| Permission | Why | Keep? |
|---|---|---|
| INTERNET, ACCESS_NETWORK_STATE | sign-in, backup, optional analysis | yes |
| POST_NOTIFICATIONS | fast reminders | yes (asked at runtime) |
| health.READ_STEPS / READ_WEIGHT / WRITE_WEIGHT / WRITE_NUTRITION | optional Health Connect | yes; needs the Health Connect declaration form plus a privacy-policy section |
| BILLING | subscription | yes |
| WAKE_LOCK, RECEIVE_BOOT_COMPLETED, FOREGROUND_SERVICE | WorkManager reminders (library-added) | yes; if Console asks for foreground-service types, declare "dataSync/none" or remove via tools:node="remove" |
| READ_GSERVICES, DYNAMIC_RECEIVER_NOT_EXPORTED | added by Firebase/AndroidX | harmless |
No camera, location, contacts or storage permissions.

## Account deletion (Play policy)
- In-app: Settings → Account → Delete account (Firebase user plus Firestore backup).
- Web: docs/web/delete-account.html. Host it at https://snapfastapp.com/delete-account and enter that URL in Data safety.

## Logins
- Shown only when Firebase is configured (the FIREBASE_* and GOOGLE_WEB_CLIENT_ID values in local.properties, plus AUTH_MICROSOFT / AUTH_APPLE flags). Otherwise the onboarding shows only the health acknowledgement and the app works fully offline.
- **Branding:** the buttons currently use neutral text labels ("Sign in with Google/Microsoft/Apple"). Before enabling them, add each company's official logo mark from its branding kit:
  - Google Identity branding guidelines
  - Microsoft identity platform branding
  - Apple Sign in with Apple HIG
  Follow each kit's rules on colours and wording. Don't modify the logos.

## Mohanashyam's checklist
1. [ ] Create a Google Play Console developer account (US$25 one-time, identity verification; personal or organisation, and an org account needs a D-U-N-S number).
2. [ ] **New personal accounts:** run a closed test with **at least 12 testers opted in for 14 continuous days** before applying for production.
3. [ ] Buy the domain (snapfastapp.com) and host /privacy and /delete-account.
4. [ ] Lawyer: review privacy-policy.md, the delete-account page, disclaimers, listing text, photo and font licences, and the "SnapFast" trademark search.
5. [ ] Doctor/dietitian: review the health texts and fasting-stage notes.
6. [ ] Firebase project: add the Android app (package com.snapfast.app) with the SHA-1/SHA-256 of the upload key **and** the Play App Signing key, then enable the Google, Email, Microsoft and Apple providers (see FIREBASE_SETUP.md).
7. [ ] Microsoft: Azure app registration (redirect from Firebase).
8. [ ] Apple: needs an Apple Developer account (US$99 a year) for a Services ID and key, even on Android. Skip Apple until then.
9. [ ] Add official logo assets to the sign-in buttons (see Logins).
10. [ ] Play Console forms: content rating, target audience 18+, Data safety, Health Connect declaration, ads = no, government/financial = no, and the health app declaration.
11. [ ] Create the subscription products in Play Billing that match the in-app IDs.
12. [ ] Upload the AAB to internal testing, then closed testing, then production. Enrol in Play App Signing (recommended).
13. [ ] Replace the 4_meal screenshot with a real-device capture if the 0 g macro rings persist.
