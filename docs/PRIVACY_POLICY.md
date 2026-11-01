# SnapFast Privacy Policy (DRAFT — review with legal counsel before publishing)

_Last updated: [DATE]_ · Contact: [YOUR SUPPORT EMAIL]

## What SnapFast stores
- Meal photos you take, meal names, calorie/macro estimates and timestamps.
- Your settings: fasting protocol, eating-window time, daily targets, reminder on/off.
- Your answers to the optional personalization questions (fasting experience, usual wake time, main meal, fasting traditions, food preferences, regions), used only on the device to build your plan.
- Food preferences and exclusions you choose (e.g. vegetarian, Jain, no pork, allergies). These can reveal religious beliefs or health information; they never leave the device except in a backup file you create yourself.
- Custom foods you add (name, portion, nutrition values and an optional photo). Photos are stored in app-private storage and are not included in the encrypted backup.
- Health conditions you choose to tell us (e.g. diabetes, pregnancy, medication), used only to show a reminder to consult your doctor. Optional, on-device only, never shared.
- Cycle data (period start dates) only if you turn on cycle-aware fasting. You enter it yourself. Since 0.9.0 SnapFast does **not** read menstruation data from Health Connect and does not request that permission.

All of this is stored **only on your device** (app-private storage and a local database). SnapFast has no account system and does not upload your photos or meal log to any server in this version.

## How photos are analyzed
By default, photos are analyzed on-device using Google ML Kit image labeling with a bundled model. [If you enable a cloud analyzer in a future version, describe the provider, what is sent, retention, and get consent here.]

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

## Children
SnapFast is not directed to children under 13 [adjust per target markets]. Fasting may not be appropriate for everyone; it is not medical advice.

## Changes
We will update this page when practices change.
