# SnapFast vision proxy

Cloudflare Worker that accepts a meal photo from the Android app and calls xAI. The product xAI key stays in the Worker secret `XAI_API_KEY`. It is never put in the app.

A production Worker is already deployed at `https://snapfast-vision.snapfast-mohanashyam.workers.dev`. On 1 Dec 2026, `GET /health` returned HTTP 200 with `ready: true`, model `grok-4.3`, App Check `staged` (not verified), quota on KV, and `zdr: false`. This repository does not store that URL or the xAI key. CI does not call xAI. A release build still needs `NUTRITION_API_URL` or the app says meal analysis is unavailable. It does not invent a Mixed meal.

Redeploy after pulling this branch so the live script matches it: up to 8 items, nutrition-label instructions, and a daily quota that increments only after `is_food: true`. The per-minute rate limit still counts every attempt. The entry file exports only `default.fetch`.

## What you must set

| Name | Where | Required |
|---|---|---|
| `XAI_API_KEY` | `wrangler secret put XAI_API_KEY --env production` | Yes. This is the only xAI key. |
| `GROK_MODEL` | `wrangler.jsonc` `env.production.vars` | Yes. Pinned to `grok-4.3` (or `grok-4.7`). Other model ids are rejected. |
| `QUOTA_KV` | KV binding, see below | Yes, unless you set `QUOTA_DISABLED=true`. |
| `DAILY_QUOTA` | var, default `30` | Yes with KV. Counts successful food analyses per uid, or per IP when the app has no Firebase uid. Rejects and provider failures do not count. The app still caps free users at 3 successful scans. |
| `RATE_PER_MINUTE` | var, default `6` | Uses the same KV namespace. |
| `VISION_ENV` | var `production` | Yes for the production env. |
| `APP_CHECK_MODE` | var, default `staged` | `staged` does not require a token. `enforce` only checks that `X-Firebase-AppCheck` is present. Neither mode verifies the JWT. |
| `XAI_ZDR` | var `true` or `false` | `true` sends `x-zero-data-retention: true`. Leave `false` until the xAI team setting is on, or the call can fail. |
| `NUTRITION_API_URL` | Android `local.properties` or the release build environment | The `https://` host Wrangler prints after deploy. Not an xAI URL. |
| `GEMINI_API_KEY` | optional secret | Only if Settings offers Gemini through this proxy. |
| `PROXY_DEV_KEY` | `.dev.vars` only | Local bypass when `APP_CHECK_MODE=enforce`. Ignored when `VISION_ENV=production`. |

`NUTRITION_API_KEY` in the Android project is an optional dev header (`X-SnapFast-Key`). Release builds clear it. Do not put `XAI_API_KEY` in the app.

`TOKEN_CAP` bounds `max_output_tokens` on every model call. The default is 1024. A value above 2048 is clamped to 2048, and a value below 64 is raised to 64. The per-minute limit is per identity: a Firebase uid of 8 to 128 letters, digits, `_`, or `-`, otherwise the IP. One person's limit does not consume another's.

`POST /coach` is the Pro coach. It takes `{ "text", "gentle", "faith", "context" }`. No photo. The system prompt is fixed in `src/coach.js`: humble, no medical claims, and a redirect to a professional for a health condition, pregnancy, an eating disorder, or medication. Eating-disorder and clinical language is answered on the worker and is not sent to the model. Gentle replies have digits removed. Faith replies that use religious wording are replaced with a neutral line. `COACH_DAILY` defaults to 12 and is a separate counter from `DAILY_QUOTA`. The message text is not logged or stored. See `docs/coach.md`.

A request with `X-SnapFast-Harness: 1` adds a `usage` object (model, tokens, latency, token cap) to a meal response. The app does not send that header, so its meal JSON stays the same. The harness in `tools/vision-harness` uses it. See `docs/vision-harness.md`.

## Request and response

`POST /` JSON:

```json
{
  "provider": "grok",
  "image_base64": "<jpeg or png, no data-url prefix>",
  "mime_type": "image/jpeg",
  "hint": "optional, max 200 characters",
  "cuisine": "gulf"
}
```

`provider` must be `grok` or `gemini`. The Android client sends `X-Firebase-AppCheck`, `Authorization: Bearer <Firebase ID token>`, and `X-SnapFast-Uid` when Firebase is configured. The uid is hashed before it is sent to xAI as `safety_identifier`.

A food response is the meal schema. `is_food: false` always has `items: []`. The exact Mixed meal fallback (350 g, 500 kcal, P25/C55/F18) is removed.

Errors are `{ "error", "message" }` and never include the upstream body:

| Status | `error` |
|---|---|
| 400 | `bad_request` or `bad_provider` |
| 401 | `unauthorized` (`APP_CHECK_MODE=enforce` and no header) |
| 403 | `cors` (browser `Origin` not in `ALLOWED_ORIGINS`) |
| 413 | `too_large` |
| 429 | `quota`, `rate_limited`, `coach_cap`, or `coach_rate` |
| 502 | `failed` |
| 503 | `unavailable` (missing key, bad env, kill switch `VISION_ENABLED=false`) |

The native app sends no `Origin`. CORS is an allowlist (`ALLOWED_ORIGINS`, comma-separated). `*` is rejected. With the default empty list, browser calls get no `Access-Control-Allow-Origin` header.

`GET /health` does not call xAI. Example:

```json
{
  "ok": true,
  "provider": "grok",
  "model": "grok-4.3",
  "ready": false,
  "app_check": "staged",
  "app_check_verified": false,
  "app_check_note": "not_required",
  "quota": "off",
  "zdr": false
}
```

`ready` is true only when production env checks pass, the kill switch is on, and `XAI_API_KEY` is set. The key itself is not returned. `GET /health?ready=1` returns 503 when `ready` is false. `app_check_verified` stays false until a Firebase project exists and `server/appcheck.js` is actually connected. Do not read `enforce` as Play Integrity verification.

xAI is called at `POST https://api.x.ai/v1/responses` with `store: false`, no `previous_response_id`, and `max_output_tokens` capped. Logs are structured codes (provider, status, `is_food`, latency). They do not include the photo, the dish name, the hint, or the key.

## Run locally

From this directory:

```bash
npm install -D wrangler
npm test
npx wrangler dev
```

Put secrets in `.dev.vars` (git-ignored), not in `wrangler.jsonc`:

```bash
XAI_API_KEY=your-xai-key
GEMINI_API_KEY=
PROXY_DEV_KEY=local-dev-only
```

`wrangler dev` uses the top-level vars (`VISION_ENV=development`, `APP_CHECK_MODE=off`). Point a debug build at the tunnel in `local.properties` (also git-ignored):

```properties
NUTRITION_API_URL=https://<your-tunnel-host>
NUTRITION_API_KEY=local-dev-only
```

## Deploy on Cloudflare Workers

You need a Cloudflare account you can log into. Nothing in this repo logs in for you.

```bash
cd proxy/vision
npm install -D wrangler
npx wrangler login
npx wrangler kv namespace create SNAPFAST_VISION_QUOTA
```

Copy the printed namespace id into `wrangler.jsonc` under `env.production`, next to `vars`:

```jsonc
"kv_namespaces": [{ "binding": "QUOTA_KV", "id": "<id printed by that command>" }]
```

Then:

```bash
npx wrangler secret put XAI_API_KEY --env production
# optional, only after the xAI team enables zero data retention:
# npx wrangler secret put is not used for XAI_ZDR — it is a var.
# Edit env.production.vars XAI_ZDR to "true" only when the team setting matches.
npm run deploy
```

`npm run deploy` is `wrangler deploy --env production`. A deploy without `--env production` publishes the development vars and will fail closed, because production checks reject `APP_CHECK_MODE=off`.

Wrangler prints a `*.workers.dev` hostname (or your custom domain, if you attached one). That hostname is `NUTRITION_API_URL`. This file does not name one, because none has been created here.

Check it:

```bash
curl -sS "https://<hostname-wrangler-printed>/health?ready=1"
```

`ready` must be true before you ship the app. `app_check_verified` will still be false.

### Android release build

Release `BuildConfig` keeps `NUTRITION_API_URL` from `local.properties` or the environment, and forces `NUTRITION_API_KEY` and `GEMINI_API_KEY` to empty. A blank URL does not fail Gradle. At runtime the client treats a missing or non-`https` URL as unavailable.

```properties
NUTRITION_API_URL=https://<hostname-wrangler-printed>
```

Do not set `XAI_API_KEY` anywhere in the Android project. There is no BuildConfig field for it.

### App Check blocker

Firebase is not configured in this repo (no `FIREBASE_APP_ID`, `FIREBASE_API_KEY`, or `FIREBASE_PROJECT_ID`). Until you create a Firebase project and add the Play app-signing SHA-256:

- Leave `APP_CHECK_MODE=staged`. Requests are accepted. Health reports `app_check_verified: false` and `app_check_note: "not_required"`.
- The app does not send `X-Firebase-AppCheck` while those values are blank. Quota is then per IP (`CF-Connecting-IP`), not per user.
- `APP_CHECK_MODE=enforce` only checks that the header is non-trivial, unless `APP_CHECK_VERIFY=true`. That flag is off by default and is documented in [docs/app-check.md](../../docs/app-check.md). When it is on, the Worker verifies the App Check JWT. Leave it off until you mean to enforce.
- Do not tell Play or users that App Check is enforced.

## Tests

No network and no API key:

```bash
npm test
```

The blanket fixture lives in `app/src/test/resources/vision/`. Non-food JSON must come back with no items and no macros.
