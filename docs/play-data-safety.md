# Play Data safety, suggested answers

Match the form to `docs/privacy.md`. These are suggestions, not a completed console form. You still have to submit them.

## Data collected

| Data | Collected | Shared | Why |
| --- | --- | --- | --- |
| Photos | Yes, only after the in-app AI consent | Yes, with the vision model through the SnapFast proxy | App functionality. Not used for ads. The proxy does not store the photo. |
| Voice or audio transcripts | Yes, only the words of a meal description, after consent | Yes, with the vision model | App functionality. The recording is recognized on the device. The transcript is sent only if the person asks for an estimate. |
| Text (typed meal descriptions) | Yes, after consent | Yes, with the vision model | App functionality. |
| Health info (meals, fasts, weight, body measurements) | On device. In the cloud only inside an encrypted backup the person chooses. A progress PDF is made on the device and shared only if the person sends it. | No, except a short fast-and-meal-name note sent with Pro coach only after a separate agreement | App functionality. SnapFast cannot read the backup. The coach note is not stored by the proxy. |
| Coach chat text | Yes, only if the person uses Pro coach | Yes, with the model through the SnapFast proxy | App functionality. History stays on the device. The proxy does not store it. |
| Email address | Only if the person signs in | No | Account, backup, and an optional circle. |
| Purchase history | Google Play handles the purchase. The app stores whether Pro is on | No | App functionality. |
| Device or other IDs | App Check token and an anonymous Firebase id, when Firebase is configured | With Firebase for abuse prevention | Fraud prevention, security, and app functionality. Not linked to a name unless the person signs in. |

## Data not collected

- Precise location. City for prayer times is chosen in the app and stays on the phone.
- Contacts, SMS, or call logs.
- Advertising IDs. There are no ads.

## Security

Data is encrypted in transit. Backups are encrypted on the device before upload.

## Deletion

The account screen can delete the cloud backup. Uninstalling removes the on-device log. Say that in the form's deletion answers.

## Privacy policy URL

Publish `docs/privacy.md` at the policy URL you enter in Play Console. Do not use an older draft that says photos stay on the device.
