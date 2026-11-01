# Changelog

## 0.2.0
- **Meal estimates:** mixed plates (up to 3 detected items), a portion slider (0.25×–3×), confidence levels (low, medium, high), suggested corrections (replace or add items), and manual value editing.
- **Cloud analyzer:** a pluggable `CloudNutritionAnalyzer`. The endpoint and key come from `local.properties` or env vars (`NUTRITION_API_URL`, `NUTRITION_API_KEY`), then BuildConfig. It falls back to the on-device analyzer when the cloud isn't configured or the call fails.
- **Manual fasting:** "Start fast now" and "End fast" buttons. A fast history is stored in Room (DB v2, migration 1→2).
- **Onboarding:** weight, height, age, sex, goal and activity level feed a Mifflin-St Jeor calculation that sets calorie, protein, carb and fat targets. The profile can be edited in Settings.
- **Play Billing:** monthly and yearly base plans, a 7-day trial offer (`trial-7d`), restore purchases, and a `PurchaseVerifier` hook (`VERIFY_URL`). A sample verification server is in `server/`.

## 0.1.0
- First MVP: photo logging, the fasting timer and protocols, the daily summary, charts, reminders, freemium with mock billing.
