# Regional pricing (Play Billing product config only — NOT set up in Play Console)

Nothing is live. These tiers mirror `domain/V09.kt` `Pricing.TIERS`. Set real prices in Play Console (Monetize → Subscriptions → base plan → regional prices) and check local tax and rounding rules.

Ramadan features are **always free** for everyone: Ramadan mode, suhoor/iftar times, Ramadan food ideas and reminders. Observance notes, cycle-aware fasting, food preferences and basic custom foods are also free (`Pricing.ALWAYS_FREE`).

| Tier | Yearly (USD reference) | Countries |
|---|---|---|
| tier_a | 29.99 | US, AE, SA, KW, QA, BH, OM, GB, DE, FR, ES, JP |
| tier_b | 19.99 | BR, MX, MY, RU, CN* |
| tier_c | 11.99 | TR, EG, PK |
| tier_d | 9.99 | IN, ID |

Countries not listed default to tier_a. *Google Play is not available in mainland China, so the CN entry is only relevant for other stores. Russia currently has Play billing restrictions; check before launch.

Machine-readable copy: `docs/data/pricing_tiers.csv`. Product ids: `snapfast_premium_yearly` (base plan `yearly`) and `snapfast_premium_monthly` (unchanged from earlier versions — confirm against `billing/`).
