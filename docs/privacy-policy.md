# SnapFast Privacy Policy (DRAFT 2.34.0, FOR LAWYER REVIEW, not yet published)
Effective date: [to be set]. Controller: [Mohanashyam Arumugam / legal entity, address, contact email to be filled].

## Summary
SnapFast works fully without an account. Your meals, fasts, weight and preferences stay on your phone unless you choose to sign in and back them up. A meal photo is sent for online analysis only when you use that feature (see Photo analysis).

## Data kept on your device
Meals and photos, fasting history, water, weight, goals, faith/diet preferences, optional health notes, and settings. These may reveal health or religious information. They stay on your device and are never sold or used for ads. Android automatic backup is off in 2.34.0. The local database and meal photos are excluded from cloud backup and from device-transfer rules.

## Optional account and backup (only if you sign in)
- **Sign-in providers:** Google, email/password, Microsoft or Apple, through Google Firebase Authentication. We receive your email address and a user ID.
- **Backup:** if you tap "Back up", your data is encrypted on your device with a passphrase only you know, then stored in Google Cloud Firestore under your user ID. We cannot read it, and a lost passphrase cannot be recovered.
- **App Check and anonymous ID:** used for security and abuse prevention.

## Photo analysis
Meal photo analysis is online by default. The first time you take or choose a meal photo, the app asks you to agree. If you agree, the photo is sent to SnapFast's vision service and then to xAI (Grok) for that request. SnapFast does not store the photo. xAI may retain the request, including the image, for a limited time under its policy (about 30 days unless a stricter zero-retention setting is enabled on the SnapFast xAI account). If you choose Gemini in Settings, the photo goes to Google instead, or through the same SnapFast service. If you decline, or if the vision service is not configured, the photo is not uploaded and no nutrition numbers are invented. Barcode scans stay on the device (ML Kit). Estimates are approximate, not medical advice. [Lawyer: confirm xAI and Google retention wording before publishing.]

## Health Connect
SnapFast reads steps and weight and writes weight and nutrition **only if you allow it**. Health Connect data is not used for ads, is not sold, and isn't transferred except as needed to provide these features, in line with the Health Connect permissions policy.

## Purchases
Purchases are handled by Google Play. We receive only your subscription status.

## No ads, no selling, no tracking
There are no ads and no third-party analytics SDKs, and we don't sell data.

## Deleting your data
- **In app:** Settings → Account → Delete account removes your account and cloud backup. Settings → Delete all data clears the device.
- **On the web:** [https://snapfastapp.com/delete-account] (request form; processed within 30 days).
- Uninstalling removes all on-device data.

## Children
SnapFast is not intended for anyone under 18.

## Security, retention and transfers
Data is encrypted in transit (TLS), and backups are end-to-end encrypted. Backups are kept until you delete them or your account. Google may process data outside your country. [Lawyer: add UAE PDPL, GDPR and India DPDP wording as applicable.]

## Not medical advice
SnapFast is a general wellness tool, not a medical device.

## Contact
[support email]
