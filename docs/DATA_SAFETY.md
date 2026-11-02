# Play Data safety — working notes (0.9.0, DRAFT, verify before submitting)

Not legal advice. Verify every SDK's current behaviour (ML Kit, Play Billing) before filling the form.

| Data type (Play category) | Collected? | Shared? | Notes |
|---|---|---|---|
| Health info — menstruation | No (not collected off-device) | No | User-entered on the device only. The Health Connect READ_MENSTRUATION permission was removed in 0.9.0. |
| Health & fitness — fasting, meals, weight, water | No (on-device only) | No | Health Connect writes and reads exercise/nutrition data only when the user turns it on. |
| Health info — self-reported conditions | No (on-device only) | No | Optional; only shows a consult-your-doctor note. Never blocks anything. |
| Photos (meal and custom-food photos) | No (on-device only) | No | Analyzed with on-device ML Kit. Never uploaded. |
| Food preferences / religious diet / allergies | No (on-device only) | No | Sensitive (may reveal religion or health). Stays on the device; included in the user's own encrypted backup file. |
| App activity / quiz answers | No (on-device only) | No | Used for the on-device plan and adaptive suggestions. |
| Purchase history | Handled by Google Play | — | The app receives the entitlement status only. |
| Diagnostics | Check ML Kit's current documentation | — | Declare anything the SDK sends. |

Data is processed ephemerally or on the device; there is no account and no server. The user can delete all data in Settings; uninstalling removes it.

## 0.9.1 additions (DRAFT)

| Data type | Collected? | Shared? | Notes |
|---|---|---|---|
| Device or other IDs (Firebase anonymous UID, App Check token) | Yes, **only when Firebase is configured** | No | Used for app security / fraud prevention (attestation) and future AI quotas. Not linked to a name or email. Declare as "Collected – App functionality, Fraud prevention, security". |
| Photos (meal photo) | Yes, **only if the user adds their own Gemini key or a cloud analyzer is set up** | Sent to the processor the user chose | Processed ephemerally; not stored by SnapFast. Declare "Photos – collected, processed ephemerally, optional". |
| Crash logs / diagnostics | No | No | Not collected in 0.9.1. Listed as off on the "What leaves your phone" screen. |
| Purchase history | Handled by Google Play | — | Trial-end date is kept on the device only, for the local reminder. |
| ED safeguard answer | No (on-device only) | No | Optional; never sent. |

Data is encrypted in transit (HTTPS) for every network call. Users can delete all on-device data in Settings.
