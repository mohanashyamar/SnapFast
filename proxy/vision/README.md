# SnapFast vision proxy (stub)

Cloudflare Worker that accepts a meal photo from the app and calls xAI. The product xAI key stays in the Worker secret `XAI_API_KEY`. It is never put in the Android app.

This folder is a stub you can run locally. Nothing here is deployed by CI, and CI does not need an xAI key.

## Request

`POST /` with JSON:

```json
{
  "provider": "grok",
  "image_base64": "<jpeg, no data-url prefix>",
  "mime_type": "image/jpeg",
  "hint": "optional",
  "cuisine": "gulf"
}
```

Headers the app sends when Firebase is configured:

- `X-Firebase-AppCheck` — App Check token
- `Authorization: Bearer <Firebase ID token>`
- `X-SnapFast-Uid` — anonymous uid, hashed before it is sent to xAI as `safety_identifier`

`provider` is `grok` (default) or `gemini`. Gemini is used only when `GEMINI_API_KEY` is set on the Worker.

## Response

The meal schema from `docs/AI_VISION_GROK_GEMINI_PLAN.md`:

```json
{
  "is_food": false,
  "needs_user_review": false,
  "confidence": 0.05,
  "reject_reason": "fabric, not a meal",
  "cuisine_hint": null,
  "items": []
}
```

If `is_food` is false, `items` is always empty. A blanket or other non-food photo must not come back as a Mixed meal.

Errors: `401` unauthorized, `429` `{ "error": "quota" }`, `503` `{ "error": "unavailable" }` when the provider key is missing, `502` `{ "error": "failed" }` when the provider call fails. The Worker does not log image bytes or dish names.

## Run locally

From this directory, with [Wrangler](https://developers.cloudflare.com/workers/wrangler/):

```bash
npm install -D wrangler
npx wrangler dev
```

Put secrets in `.dev.vars` (git-ignored), not in `wrangler.jsonc`:

```bash
XAI_API_KEY=your-xai-key
# optional
GEMINI_API_KEY=
PROXY_DEV_KEY=local-dev-only
```

Point a debug build at the local tunnel with `local.properties` (also git-ignored):

```properties
NUTRITION_API_URL=https://<your-tunnel-host>
NUTRITION_API_KEY=local-dev-only
```

`NUTRITION_API_KEY` is only the dev header `X-SnapFast-Key`. It is not the xAI key. Leave it blank in any build you ship. Production should set `APP_CHECK_MODE=enforce` and verify the App Check JWT (this stub only checks that the header is present, plus an optional dev key).

`GET /health` returns `{ "ok": true, "provider": "grok" }` and does not call xAI.

## Deploy

```bash
npx wrangler secret put XAI_API_KEY
npx wrangler deploy
```

Optional settings:

| Secret or var | Purpose |
|---|---|
| `GROK_MODEL` | Default `grok-4.3`. Use `grok-4.7` if you want the higher-quality model. |
| `XAI_ZDR` | `true` sends `x-zero-data-retention: true`. Confirm the team setting in the xAI console. |
| `XAI_BASE_URL` | Default `https://api.x.ai/v1`. |
| `GEMINI_API_KEY` / `GEMINI_MODEL` | Optional alternate. Prefer a paid key. |
| `APP_CHECK_MODE` | `off` for local dev, `enforce` in production. |
| `DAILY_QUOTA` | Backstop per uid. Requires a `QUOTA_KV` binding. `0` or unset means no server cap. The app already limits free scans. |
| `PROXY_DEV_KEY` | Dev-only bypass when App Check is enforced. |

The Worker calls `POST https://api.x.ai/v1/responses` with `store: false` and a strict JSON schema. xAI can still retain requests under its own policy (about 30 days unless Zero Data Retention is on). Say that in the privacy policy. Do not log the request body.

## Tests

No network and no API key:

```bash
node --test
```

The blanket regression fixture lives in `app/src/test/resources/vision/`. Both this script and the Android unit tests require that non-food JSON to come back with no items and no macros.
