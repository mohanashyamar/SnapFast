# SnapFast Privacy Policy (DRAFT — review with legal counsel before publishing)

_Last updated: 2.35.0_ · Contact: [YOUR SUPPORT EMAIL]

## What SnapFast stores
- Meal photos you take, meal names, calorie/macro estimates and timestamps.
- Your settings: fasting protocol, eating-window time, daily targets, reminder on/off.
- Your answers to the optional personalization questions (fasting experience, usual wake time, main meal, fasting traditions, food preferences, regions), used only on the device to build your plan.
- Food preferences and exclusions you choose (e.g. vegetarian, Jain, no pork, allergies). These can reveal religious beliefs or health information; they never leave the device except in a backup file you create yourself.
- Custom foods you add (name, portion, nutrition values and an optional photo). Photos are stored in app-private storage and are not included in the encrypted backup.
- Health conditions you choose to tell us (e.g. diabetes, pregnancy, medication), used only to show a reminder to consult your doctor. Optional, on-device only, never shared.
- Cycle data (period start dates) only if you turn on cycle-aware fasting. You enter it yourself. Since 0.9.0 SnapFast does **not** read menstruation data from Health Connect and does not request that permission.

Your meal log, settings, and health notes stay **on your device** (app-private storage and a local database). As of 2.35.0, Android automatic backup is off, and the local database and meal photos are excluded from cloud backup and from device-transfer rules. A meal photo is uploaded only when you agree and ask for an estimate. SnapFast does not keep that photo. See "How photos are analyzed".

## How photos are analyzed
Meal photo analysis is online. The photo is sent to SnapFast's vision service, which forwards it to xAI (Grok) for that request. SnapFast does not store the photo. xAI may keep the request for a limited time (about 30 days unless zero data retention is enabled for the SnapFast account). If you choose Gemini in Settings, the photo is sent to Google instead. Barcode reading stays on the device with ML Kit. The app does not invent nutrition numbers when a photo is not food.

## Purchases
Subscriptions are processed by Google Play. SnapFast receives purchase status/tokens from Google Play to unlock Premium; it does not receive your payment card details. See Google's privacy policy.

## Third-party libraries
Google Play Billing and Google ML Kit are included. Google ML Kit may send diagnostic/usage data to Google — confirm current behaviour in Google's ML Kit documentation and disclose it accurately in the Play Data safety form.

## Ads
This version contains ad **placeholders only**; no ad SDK is integrated. If you add one, update this policy.

## Notifications
Optional reminders are scheduled locally with Android WorkManager.

## Deleting your data
Settings → Privacy → "Delete all my data" removes all meals and photos. Uninstalling the app removes everything. Backups are disabled (`allowBackup=false`).

## What leaves your phone (0.9.1)
The app has a "What leaves your phone" screen (Settings → Privacy). Only these can leave the device:
- **Grok (xAI), via SnapFast:** the meal photo you scan when online meal analysis is used. SnapFast does not keep the photo.
- **Google Gemini:** the meal photo, only if you choose Gemini in Settings.
- **Google Play Billing:** your purchase and subscription status.
- **Firebase App Check and anonymous sign-in (Google):** a device-integrity check and a random ID, with no name or email, sent with a meal photo when Firebase is enabled in a build. Play Integrity is not verified until that project exists. The photo itself goes to Grok as described above.
- **Crash logs:** not collected. If added later, they will be opt-in.

Your answer to the optional "gentle support around food" question and your trial end date stay on the device.

## Children
SnapFast is not directed to children under 13 [adjust per target markets]. Fasting may not be appropriate for everyone; it is not medical advice.

## Changes
We will update this page when practices change.
