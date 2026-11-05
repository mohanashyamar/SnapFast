# Play Data safety — working notes (0.9.0, DRAFT, verify before submitting)

Not legal advice. Verify every SDK's current behaviour (ML Kit, Play Billing) before filling the form.

| Data type (Play category) | Collected? | Shared? | Notes |
|---|---|---|---|
| Health info — menstruation | No (not collected off-device) | No | User-entered on the device only. The Health Connect READ_MENSTRUATION permission was removed in 0.9.0. |
| Health & fitness — fasting, meals, weight, water | No (on-device only) | No | Health Connect writes and reads exercise/nutrition data only when the user turns it on. |
| Health info — self-reported conditions | No (on-device only) | No | Optional; only shows a consult-your-doctor note. Never blocks anything. |
| Photos (meal photo) | Yes, when online meal analysis is used | Sent to xAI (Grok) via SnapFast; Gemini only if that analyzer is selected | SnapFast does not store the photo. xAI may retain the request for a limited time. Barcode scans stay on device. Custom-food photos stay on device. |
| Food preferences / religious diet / allergies | No (on-device only) | No | Sensitive (may reveal religion or health). Stays on the device; included in the user's own encrypted backup file. |
| App activity / quiz answers | No (on-device only) | No | Used for the on-device plan and adaptive suggestions. |
| Purchase history | Handled by Google Play | — | The app receives the entitlement status only. |
| Diagnostics | Check ML Kit's current documentation | — | Declare anything the SDK sends. |

Meal photos are sent for online analysis when the user agrees and a vision URL is configured. They are not stored by SnapFast. A release build with a blank `NUTRITION_API_URL` does not upload the photo. The rows below describe the app once that URL is set. Other data stays on the device. The user can delete all on-device data in Settings; uninstalling removes it.

## 0.9.1 additions (DRAFT)

| Data type | Collected? | Shared? | Notes |
|---|---|---|---|
| Device or other IDs (Firebase anonymous UID, App Check token) | Yes, **only when Firebase is configured** | No | Used for app security and to authorize meal-photo analysis. Not linked to a name or email. Declare as "Collected – App functionality, Fraud prevention, security". |
| Photos (meal photo) | Yes, when the user analyzes a meal photo with the online analyzer (Grok by default) | xAI via the SnapFast proxy; Google only if Gemini is selected | Not stored by SnapFast. Declare "Photos – collected, shared with the vision provider, ephemeral on SnapFast, user-initiated". |
| Crash logs / diagnostics | No | No | Not collected in 0.9.1. Listed as off on the "What leaves your phone" screen. |
| Purchase history | Handled by Google Play | — | Trial-end date is kept on the device only, for the local reminder. |
| ED safeguard answer | No (on-device only) | No | Optional; never sent. |

Data is encrypted in transit (HTTPS) for every network call. Users can delete all on-device data in Settings.
