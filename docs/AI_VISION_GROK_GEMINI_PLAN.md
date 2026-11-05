# SnapFast AI Vision Plan — Grok (primary) + Gemini (optional)

**Status:** Research + plan only. No code in this change.  
**Date checked:** 5 Nov 2026 (Asia/Dubai).  
**Product rule:** Meal photo analysis is **online-only**. **Grok (xAI) is the default / first-class model.** Gemini is a supported alternate. On-device ML Kit Image Labeling must **not** analyze meals going forward (barcode scanning may keep ML Kit).

---

## 1. Goals and non-goals

### Goals
- Replace the current ML Kit → FoodDb → silent **"Mixed meal"** path for meal photos.
- Make **Grok (xAI)** the **default** online meal analyzer for SnapFast end users.
- Keep **Gemini (Google)** as an optional alternate online analyzer (Settings picker).
- Require an explicit **`is_food`** decision; reject non-food (blankets, rooms, empty plates) instead of inventing macros.
- Never invent macros when unsure — surface a clear UI and let the user edit / pick from the dish DB.
- Prefer a **backend proxy** (App Check / Firebase) so production API keys never ship in the APK.
- Align privacy policy, Data safety, and “What leaves your phone” with the new path.
- Stay English-only for model prompts/output for now; faith-neutral wording; no holy symbols; doctor warnings unchanged.

### Non-goals (this plan)
- Implementing analyzers, shipping keys, or burning build credits.
- On-device food vision (MediaPipe / TFLite custom classifiers) as a meal analyzer.
- Dropping ML Kit **barcode** scanning.
- Medical-grade nutrition claims; estimates remain approximate wellness tooling.
- Parallel dual-model consensus in v1 (can be a later premium experiment).
- Training or fine-tuning custom models.

---

## 2. Current state (brief)

| Piece | Today |
|---|---|
| Default analyzer | `on_device` (`OnDeviceMealAnalyzer` + ML Kit Image Labeling → `FoodDb`) |
| Silent fallback | `FoodDb.default` = **Mixed meal** 350 g / 500 kcal / P25 / C55 / F18 at confidence 0.2 |
| Optional Gemini | `GeminiVisionAnalyzer` — BYO key in Settings or `GEMINI_API_KEY` in `local.properties`; model default `gemini-2.5-flash`; JSON via `responseMimeType`; still **falls back to on-device** on any miss |
| Cloud stub | `CloudNutritionAnalyzer` via `NUTRITION_API_URL` / key; also falls back on-device |
| Settings | Radio: `on_device` \| `gemini` \| `cloud` |
| Barcode | `BarcodeReader` — ML Kit barcode only (keep) |
| Privacy drafts | Still say “analysed on-device (ML Kit)” by default (`docs/privacy-policy.md`, `PRIVACY_POLICY.md`, `DATA_SAFETY.md`) |
| Incident | Blanket photo → Mixed meal — proves heuristic fallback is unsafe for store / trust |

Code anchors: `app/.../ai/MealAnalyzer.kt`, `SnapFastApp.kt` (`analyzer` when), `data/Data.kt` (`analyzer` default `"on_device"`), `docs/GEMINI.md`.

---

## 3. Product primacy: Grok first

User clarification: **“I want to use Grok models as it now comes with our own.”**

Interpretation for SnapFast (honest, no invented free embedded key):

1. **Product-owned xAI key (recommended for end users):** SnapFast’s developer account holds an **xAI API key** on a **server proxy**. End users get Grok meal analysis through SnapFast without pasting a key. SnapFast (or its billing) pays xAI usage. This is what “our own” means in a shipped Play app.
2. **Grok Bot / Cursor / SuperGrok chat access is not an Android SDK key.** Chat or Grok Bot entitlements do **not** automatically give every SnapFast install a free vision API. Do not ship a chat session token or bot credential in the APK.
3. **BYO xAI key** remains an **advanced / power-user / developer** option (parity with today’s Gemini BYO), never the production default.
4. **Gemini** stays available as an **optional alternate** (Firebase AI Logic preferred, or BYO Google AI Studio key for advanced users).

**Default analyzer going forward:** `grok` (proxied).  
**Settings order:** Grok (default) → Gemini → (optional Advanced: BYO keys).  
**Remove** `on_device` as a meal-analyzer choice in production UI.

---

## 4. Research summary (cited; checked 5 Nov 2026)

### 4.1 xAI Grok — vision / API

| Topic | Finding | Source |
|---|---|---|
| Vision | Chat/Responses models accept **image + text** input, text out. Formats: JPEG/PNG, max **20 MiB**, base64 data URL or public URL. Prefer **not** storing request/response history when sending images. | [Image Understanding](https://docs.x.ai/developers/model-capabilities/images/understanding) |
| Flagship model | `grok-4.7` — text+image in, text out; context 500k; knowledge cutoff May 2026 | [Models](https://docs.x.ai/developers/models), [Grok 4.7 guide](https://docs.x.ai/developers/grok-4-7) |
| Pricing (global, &lt;200k prompt) | `grok-4.7` / `grok-4.6`: **$2.00 / 1M in**, **$6.00 / 1M out**, cached in $0.50. `grok-4.3` / `grok-4.20-*`: **$1.25 / $2.50**. Long-context (≥200k) doubles. | [Pricing](https://docs.x.ai/developers/pricing) |
| Cheaper “Fast” | Historical `grok-4-fast-*` news (~$0.20/$0.50) — **not listed** on current public Models/Pricing tables (5 Nov 2026). Re-check console before pinning a Fast ID. Do **not** rely on unlisted IDs in production configs. | [x.ai news](https://x.ai/news/grok-4-fast) vs [Models](https://docs.x.ai/developers/models) |
| Structured JSON | `response_format` / Chat Completions `json_schema` (strict) or Responses `text.format` json_schema. Guaranteed schema match for supported keywords. | [Structured Outputs](https://docs.x.ai/developers/model-capabilities/text/structured-outputs) |
| Auth | `Authorization: Bearer $XAI_API_KEY` → `https://api.x.ai/v1` (Responses or Chat Completions). Account + credits at [console.x.ai](https://console.x.ai). | [Quickstart](https://docs.x.ai/developers/quickstart) |
| Retention | Default: requests/responses stored **30 days** (encrypted), **not** used for training without permission. Optional team-wide **Zero Data Retention (ZDR)** — disables stateful Responses, Files, Batch, etc. Header `x-zero-data-retention`. For meal photos, prefer **stateless** calls + disable store-on-server; evaluate ZDR for health-adjacent photos. | [Security FAQ](https://docs.x.ai/developers/faq/security) |
| Abuse attribution | Send hashed `safety_identifier` per end user when many users share one product key. | Same |
| US region | `https://us.api.x.ai/v1` — US processing, **+10%** token price; currently `grok-4.7` / `grok-4.6` only. | [Pricing](https://docs.x.ai/developers/pricing) / Regional docs |
| Availability | Model access can vary by geography / account. UAE developer must confirm console signup and API reachability from the proxy region. | Pricing “Billing and Availability” |
| Keys | Never commit; rotate; GitHub secret scanning disables leaked keys. | Security FAQ |

**Cost sketch (Grok, rough):** Resize meal JPEG to ~1024 px long edge (already done in Gemini path). Assume ~1–2k image tokens + ~400 prompt + ~300 JSON out ≈ **2–3k in / 0.3–0.5k out** per photo (exact image tokenization not publicly tabulated like Gemini’s; measure with usage metadata).  
- At `grok-4.3` ($1.25 / $2.50): ~**$0.003–0.006** / photo → **~$3–6 / 1k photos**.  
- At `grok-4.7` ($2 / $6): ~**$0.005–0.010** / photo → **~$5–10 / 1k photos**.  
Re-measure after first 100 proxied calls.

### 4.2 Google Gemini — vision / mobile path

| Topic | Finding | Source |
|---|---|---|
| Models | Current app default `gemini-2.5-flash` is aging (retirement notes toward late 2026). Prefer newer Flash / Flash-Lite family for food JSON, e.g. **`gemini-3.1-flash-lite`** or project’s current Flash stable (`gemini-3.5-flash-lite` / console alias). Pin a dated ID in BuildConfig; keep a fallback alias. | [Pricing](https://ai.google.dev/gemini-api/docs/pricing), model cards |
| Pricing (paid, indicative) | `gemini-3.1-flash-lite`: **~$0.25 / 1M in**, **~$1.50 / 1M out**. Free tier exists but “used to improve products” = Yes — **avoid free tier for meal photos**. | Same |
| Image tokens (Gemini 3+) | `media_resolution`: low 280 / medium 560 / high(default) **1120** / ultra 2240 per image. Food plates: start **medium** (560) for cost; bump to high if portion accuracy suffers. | [Media resolution](https://ai.google.dev/gemini-api/docs/media-resolution) |
| Structured JSON | `generationConfig.responseMimeType = application/json` + `responseSchema` (already partially used). | Existing `GeminiVisionAnalyzer` + Gemini docs |
| Mobile-safe path | **Firebase AI Logic** proxies Gemini; **API key stays server-side**; **App Check** required (auto-enforcement era; required from **2 Nov 2026** for AI Logic). Play Integrity for production. | [Firebase AI Logic](https://firebase.google.com/docs/ai-logic), [App Check](https://firebase.google.com/docs/ai-logic/app-check) |
| Direct AI Studio key in APK | **Forbidden for production.** BYO in Settings = advanced only (user’s own key, on-device storage) — same posture as today. | `docs/GEMINI.md`, Firebase security checklist |

**Cost sketch (Gemini Flash-Lite, medium res):** ~560 image + 400 text in + 300 out ≈  
`(960 × $0.25 + 300 × $1.50) / 1e6` ≈ **~$0.0007 / photo** → **~$0.70 / 1k photos**.  
High res (~1120 image): ~**$1.0–1.5 / 1k**. Still cheaper than Grok at public list prices — **cost is not why Grok is default; product primacy is.**

### 4.3 Grok vs Gemini for SnapFast meals

| Dimension | Grok (default) | Gemini (optional) |
|---|---|---|
| Role | **Primary** experience | Alternate / A-B / region failover |
| Food ID accuracy | Strong multimodal; verify with SnapFast dish set | Very strong on food; mature vision stack |
| “Not food” refusal | Prompt + schema `is_food`; must test blanket case | Same contract; historically good at refusal when prompted |
| Hallucinated macros | Both will invent if asked — **schema + prompt must forbid** when `is_food=false` or low confidence | Same |
| Latency | Reasoning models can be slower; prefer non-reasoning / low reasoning for meals | Flash-Lite tuned for low latency |
| Cost / 1k photos | ~$3–10 (model-dependent) | ~$0.7–2 |
| Mobile key safety | **No** first-party mobile SDK with App Check equivalent — **must use SnapFast backend proxy** | Firebase AI Logic + App Check is the documented path |
| Retention | 30-day default; ZDR optional | Google AI / Firebase policies; paid tier “improve products = No” |
| Region | Confirm UAE → proxy → api.x.ai | Firebase region + Google AI |

### 4.4 Dual-model strategies (phased)

| Strategy | When | Notes |
|---|---|---|
| **A. User picker (ship first)** | Settings: Grok (default) / Gemini | Simple; matches “both, Grok first” |
| **B. Auto primary+fallback** | Grok fails (5xx / timeout) → one Gemini retry | Only if both configured; never fall back to ML Kit Mixed meal |
| **C. Cost tier** | Free quota on Grok; Premium raises quota; Gemini as “use my Google key” | Aligns with `docs/PRICING.md` Premium |
| **D. Parallel consensus** | Later experiment | 2× cost; only if accuracy metrics justify |

**Recommended ship:** A + soft B (timeout/5xx only) + C quotas. Skip D initially.

---

## 5. Recommended architecture

```
[Android app]
  Camera / gallery JPEG (resize ≤1024, q≈80, strip EXIF GPS)
        │
        ▼
  MealAnalyzer router (default = grok)
        │
        ├──► SnapFast Vision Proxy (Cloud Function / Worker / Firebase Callables)
        │       • Verify Firebase App Check (+ optional Auth UID)
        │       • Per-UID daily quota
        │       • Hash safety_identifier for xAI
        │       • Choose provider: grok | gemini
        │       • Forward image + prompt + JSON schema
        │       • Do NOT log/store image bytes (ephemeral)
        │       • Return MealEstimate JSON
        │
        │   Grok path:  proxy → https://api.x.ai/v1/responses (or chat.completions)
        │               Authorization: Bearer XAI_API_KEY (server secret)
        │               store: false / no previous_response_id; consider ZDR team
        │
        │   Gemini path: Firebase AI Logic SDK (client) OR same proxy → Google AI
        │               App Check enforced; Google key server-side
        │
        └──► Advanced BYO (optional): device holds user key → direct HTTPS
                (dev/power users only; warn in UI; still no Mixed-meal fallback)

[Barcode path — unchanged]
  BarcodeReader (ML Kit) → product lookup (separate from meal vision)
```

### Why proxy is mandatory for Grok-as-default
- Shipping an xAI key in the APK = key theft + unbounded spend.
- xAI has no Firebase-AI-Logic-equivalent client proxy; SnapFast must own one.
- Quotas, kill-switch, model ID swaps, and privacy (no photo retention) live on the server.

### Existing stub to evolve
`CloudNutritionAnalyzer` + `NUTRITION_API_URL` is already the right *shape* (POST base64 JPEG → JSON items). Evolve it into **`SnapFastVisionProxy`** with provider field `grok|gemini`, richer schema (`is_food`, confidence, reject_reason), and **no on-device fallback**.

---

## 6. Model matrix

| Role | Model ID (pin now) | Fallback if renamed | Rationale |
|---|---|---|---|
| **Default — Grok meal** | `grok-4.3` **or** `grok-4.20-0309-non-reasoning` (confirm vision on console) | `grok-4.7` | Lower $ than 4.7; enough for plate ID + JSON. If vision-only on 4.7/4.6 in your account, pin `grok-4.7` with **low** reasoning. |
| Grok quality / hard plates | `grok-4.7` | alias `grok-4.7-latest` if offered | Use for Premium or Auto-retry when confidence low |
| **Optional — Gemini meal** | `gemini-3.1-flash-lite` (or console’s current Flash-Lite) | `gemini-2.5-flash` while still available | Cheap, structured JSON, Firebase AI Logic friendly |
| Gemini quality bump | Current Flash non-Lite | — | Optional |
| Do not use | Imagine / image-gen models | — | Wrong modality (generation, not understanding) |
| Do not use | Free Gemini tier for production meals | — | Data may improve Google products |

Config: server Remote Config / env `GROK_MODEL`, `GEMINI_MODEL` — change without APK release.

---

## 7. Prompt + JSON contract

### Shared system / instruction (English, faith-neutral)

```
You are SnapFast’s meal estimator. Analyze ONLY whether the photo shows edible food
intended to be eaten now (a meal, snack, drink, or packaged food).

Rules:
- If the image is NOT food (fabric, furniture, people, scenery, documents, empty table,
  pets, etc.), set is_food=false, items=[], confidence<=0.2, and a short reject_reason.
  Do NOT invent a dish or macros.
- If food is unclear / too dark / heavily occluded, set is_food=true only if you are
  reasonably sure; otherwise is_food=false or needs_user_review=true with empty or
  partial items. Never invent precise macros when unsure — leave macros null and set
  needs_user_review=true.
- Names in plain English. Prefer common dish names. Optional cuisine_hint from:
  gulf, us, uk, de, fr, es, br, mx, tr, id, in_n, in_s, jp (or null).
- Respect dietary context only if provided in the user hint (e.g. vegetarian). Do not
  add religious symbols, scripture, or faith branding in any field.
- Max 4 items. Estimate grams from visible volume vs typical plate/bowl.
- Estimates are approximate wellness figures, not medical advice.
- Reply with JSON matching the schema only.
```

### Schema (conceptual)

```json
{
  "is_food": true,
  "needs_user_review": false,
  "confidence": 0.0,
  "reject_reason": null,
  "cuisine_hint": null,
  "items": [
    {
      "name": "Grilled chicken",
      "grams": 150,
      "calories": 250,
      "protein_g": 45,
      "carbs_g": 0,
      "fat_g": 7
    }
  ]
}
```

Validation on client/proxy:
1. Parse JSON (structured output preferred).
2. If `!is_food` → UI reject; **do not** map to FoodDb.default.
3. If `needs_user_review` or `confidence < 0.45` → show editor with suggestions; macros editable.
4. If item names match `CuisineDb` / `FoodDb` → scale DB macros by grams (keep today’s gemini+db behavior); mark `source = grok+db` / `gemini+db`.
5. If macros null → user must confirm before “Add to journal”.

### Result type extension (later code)
Add to `MealEstimate` (or wrapper): `isFood: Boolean`, `rejectReason: String?`, `needsUserReview: Boolean`.  
`analyze()` should **not** throw into Mixed meal; return a typed Reject / Review / Ok.

---

## 8. UX

### Settings → AI analyzer
1. **Grok (recommended)** — default; “Photo is sent securely for analysis. Estimates only.”
2. **Gemini** — optional; same privacy line.
3. **Advanced** (collapsed): BYO xAI key / BYO Gemini key — “Your key, your bill; stored only on this device.”
4. Remove **On-device (ML Kit)** from meal analyzer list in production builds (or hide behind debug).

### Offline / errors
- No network → clear message: “Meal photo analysis needs a connection.” Offer **manual add** / barcode. **Never** Mixed meal.
- Quota exceeded → “Daily scan limit reached” + Premium upsell (gentle) or try tomorrow.
- Provider error → soft failover once (if Auto), else retry / manual.
- Non-food → “That doesn’t look like a meal. Try a clearer photo of your plate.” + Manual add.

### Quotas (proposal — open decision)
| Tier | Scans / day | Notes |
|---|---|---|
| Free | 3 | Enough for suhoor / iftar / one snack; protects xAI bill |
| Premium | 30 (or unlimited soft-cap 100) | Align with `Pricing.TIERS` |
| BYO key | Unlimited (user’s key) | Still rate-limit abuse on proxy if routed |

### Privacy copy updates
- Settings → “What leaves your phone”: **Grok (xAI)** and **Gemini (Google)** when online analysis runs.
- First online scan: one-time consent sheet (photo leaves device for that request; not stored by SnapFast; provider retention link).
- Keep doctor / gentle-support warnings unchanged (`docs/SAFETY.md`).
- Ramadan / faith modes: analyzer must not inject religious imagery or labels; cuisine hints only.

---

## 9. Security and Play compliance

| Topic | Action |
|---|---|
| API keys | Server secrets only (xAI + Google). Never in APK / git. BYO optional on-device EncryptedSharedPreferences. |
| App Check | Enforce for vision proxy + Firebase AI Logic (Play Integrity). |
| Photos | Ephemeral processing; **do not** write meal JPEGs to server disk/logs. Prefer xAI ZDR or store=false; document Google retention. |
| Logging | Log provider, latency, token counts, reject rates — **not** image bytes or dish names that could be sensitive, unless hashed aggregates. |
| Data safety | Update: Photos **collected/processed** when online analyzer used; shared with xAI and/or Google; ephemeral; optional. Health-adjacent → lawyer review. |
| Privacy policy | Replace “analysed on-device (ML Kit)” default with Grok-default online path; list processors; retention; deletion. |
| Account deletion | Deleting account must wipe quota counters / server-side UID mapping; on-device photos already local. Web delete form stays. |
| Children | Keep 18+ posture in draft policy. |
| Billing abuse | Quotas + App Check + `safety_identifier`; kill-switch Remote Config `vision_enabled=false`. |

Draft diffs to schedule (not in this PR): `docs/privacy-policy.md`, `PRIVACY_POLICY.md`, `DATA_SAFETY.md`, `GEMINI.md` → expand to `AI_VISION.md` pointer.

---

## 10. Cost ranges (public list prices, 5 Nov 2026)

Assumptions: ~1k users × 3 free scans/day worst case = 3k photos/day — **cap with quotas**. Realistic early: 1–5k photos/month.

| Provider / model | Est. / photo | / 1k photos | Notes |
|---|---|---|---|
| Grok 4.3-class | $0.003–0.006 | **$3–6** | Preferred cost default if vision-capable on account |
| Grok 4.7 | $0.005–0.010 | **$5–10** | Quality default |
| Gemini 3.1 Flash-Lite (medium) | ~$0.0007 | **~$0.70** | Cheap alternate |
| Gemini Flash-Lite (high) | ~$0.001–0.0015 | **~$1–1.5** | |

**Budget example:** 10k Grok scans/month @ $6/1k ≈ **$60/month** COGS — plan Premium conversion or free-tier caps so ads/IAP cover it (`docs/PRICING.md` still Play Billing only).

---

## 11. Migration from ML Kit default

| Phase | Change | Risk |
|---|---|---|
| **0 — Plan** (this doc) | Research + decisions | — |
| **1 — Feature flag** | Remote Config / BuildConfig `VISION_ONLINE_DEFAULT=true`; debug can still force old path | Low |
| **2 — Proxy MVP** | Deploy vision proxy with Grok only; Settings default `grok`; reject non-food; **remove Mixed-meal fallback** from online path | Medium |
| **3 — Gemini alternate** | Firebase AI Logic or proxy Gemini; Settings picker | Medium |
| **4 — Remove meal ML Kit** | Delete / gate `OnDeviceMealAnalyzer` for meals; migrate stored `analyzer=on_device` → `grok` | Medium |
| **5 — Keep barcode ML Kit** | `BarcodeReader` unchanged; optionally slim ML Kit deps to barcode artifact only | Low |
| **6 — Docs / Play** | Privacy, Data safety, GEMINI.md → AI vision doc; store listing “online meal analysis” | Lawyer |

**Hard rule from phase 2 onward:** any failure → user-visible error or manual entry — **never** `FoodDb.default`.

---

## 12. Test plan

| Case | Expected |
|---|---|
| Blanket / fabric (repro) | `is_food=false`; no macros; no Add-to-journal enabled |
| Empty plate / table | Reject or needs_user_review |
| Clear single dish | Ok; name + grams; DB match when possible |
| Multi-item plate | ≤4 items; editable |
| Packaged food + barcode | Barcode path preferred when code readable; photo path secondary |
| Dark / blurry | needs_user_review or reject — not Mixed meal |
| Offline | Clear offline message |
| Quota exceeded | Friendly limit UI |
| Faith / Ramadan context | No religious imagery in response fields; cuisine hint only |
| BYO vs proxied | Both honor same schema; proxied uses App Check |
| Kill-switch | Remote Config disables online vision without crashing |

Automate schema unit tests (parse / reject / review). Manual Roborazzi for reject UI later.

---

## 13. Open decisions (need user)

1. **Who pays for Grok for end users?** ✅ **DECIDED (5 Nov 2026):** **A** — SnapFast proxied xAI key; product pays (user: Grok plan includes API usage); customers never BYO. Free daily quota + Premium raises quota. BYO remains advanced/dev only, never required for commercial use.  
   - ~~B / C rejected~~ — commercial app cannot expect customers to bring keys.
2. **Primary model pin:** `grok-4.3` / non-reasoning vs `grok-4.7` after console vision check.
3. **xAI Zero Data Retention** on for the SnapFast team? (Stricter privacy vs losing Batch/stateful features — fine for stateless meal calls.)
4. **Proxy host:** Firebase Callable / Cloud Functions vs Cloudflare Worker (user already has Cloudflare MCP) vs custom `NUTRITION_API_URL`.
5. **Gemini path:** Firebase AI Logic client vs everything through the same SnapFast proxy.
6. **Free scans / day** (proposal 3) and Premium cap.
7. **Soft failover** Grok→Gemini on error? (costs Google too)
8. **Drop ML Kit image-labeling dependency entirely** once meal path is online, keeping barcode only?
9. **US regional xAI endpoint** (+10%) for data residency, or global?
10. Lawyer + clinician sign-off timing relative to enabling online-by-default.

---

## 14. Implementation order (small PRs — later sessions)

1. **Schema + MealEstimate reject/review types** + unit tests; stop returning `FoodDb.default` from online parsers.  
2. **Vision proxy skeleton** (Auth/App Check, quota, echo health); wire `NUTRITION_API_URL`.  
3. **GrokVisionAnalyzer / proxy provider=grok** with structured JSON; default Settings = `grok`.  
4. **UX:** offline, reject, quota, first-run consent.  
5. **Gemini alternate** via Firebase AI Logic or proxy.  
6. **Migrate settings** `on_device`→`grok`; hide on-device in release.  
7. **Privacy / Data safety / GEMINI.md** updates; Play form.  
8. **Deps cleanup:** ML Kit labeling optional/removed; barcode retained.  
9. **Telemetry + cost dashboards** (tokens, reject rate, blanket regression fixture).  
10. **Premium quota** tied to Play Billing entitlements.

No APK/AAB build required for steps 1–2 docs+proxy stubs if done carefully; still wait for user “go” before coding.

---

## 15. Blockers and risks

| Blocker / risk | Mitigation |
|---|---|
| xAI console signup / billing / region for UAE developer | Confirm before coding; proxy can run in EU/US even if phone is in UAE |
| Unlisted Fast models | Stick to Models page IDs |
| Grok image tokenization opaque | Measure real $/photo in first week |
| Default 30-day xAI retention of prompts (includes image) | Stateless calls + ZDR evaluation + privacy disclosure |
| Embedding any “Grok Bot” credential | **Never** — product xAI API key on server only |
| Firebase not configured yet | Proxy + Grok can ship before full Auth; App Check still needed for abuse |
| Cost runaway | Quotas, App Check, kill-switch, budget alerts on xAI console |
| Hallucinations | `is_food` + needs_user_review + DB scaling + no silent Mixed meal |
| Play Data safety / health | Lawyer review before online-default release |

---

## 16. Doc touchpoints after approval

- Replace/expand `docs/GEMINI.md` → short pointer to this plan + setup.  
- Update `docs/privacy-policy.md` § Photo analysis.  
- Update `docs/DATA_SAFETY.md` photos row.  
- Note in `docs/UI_UPGRADE_V1.3_PLAN.md` / roadmap: online vision default.  
- Keep `docs/PRICING.md` in sync when AI quotas become Premium features.

---

## 17. Executive one-liner

**Ship meal vision as online-only with Grok (xAI) as the default via a SnapFast-paid proxy, Gemini as an optional alternate, strict `is_food` rejection (no Mixed-meal fallback), and clear quotas/privacy — after the user picks who pays and where the proxy lives.**

