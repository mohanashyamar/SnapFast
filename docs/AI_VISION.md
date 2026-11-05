# SnapFast meal vision

Meal photos are analyzed **online**. **Grok** is the default, through a SnapFast proxy that holds the xAI key. **Gemini** is an optional alternate in Settings. The app does not label meals with ML Kit, and it does not invent a Mixed meal when a photo is not food.

Research and product notes: [AI_VISION_GROK_GEMINI_PLAN.md](AI_VISION_GROK_GEMINI_PLAN.md).

## What the app does

1. Settings default is `analyzer=grok`. Older `on_device` and `cloud` values are read as `grok`. Release builds hide the on-device meal choice. Barcode scanning still uses ML Kit.
2. The client resizes the JPEG (long edge about 1024 px, quality 80, EXIF stripped) and `POST`s it to `NUTRITION_API_URL` with `"provider":"grok"`.
3. The response must include `is_food`. Non-food, offline, quota, and provider failures return an empty estimate and a message. They never fall back to `FoodDb.default` (Mixed meal, 500 kcal).
4. If a direct Gemini key is set and Grok times out or returns a server error, the app tries Gemini once. A reject (not food) does not fail over.
5. Low confidence or unknown macros ask the user to check before adding to the journal.

No xAI key is compiled into the APK. `NUTRITION_API_KEY` in `local.properties` is only an optional dev header for the proxy (`X-SnapFast-Key`).

## Proxy

See [proxy/vision/README.md](../proxy/vision/README.md). Unit tests mock HTTP. CI does not call xAI.

## Privacy

When someone analyzes a meal photo online, the photo is sent to the SnapFast proxy and then to xAI (Grok). SnapFast does not store the photo. xAI may retain the request for a limited time; the proxy asks for `store: false` and can send the zero-data-retention header. Gemini receives a photo only if that analyzer is selected. See `docs/privacy-policy.md` and `docs/DATA_SAFETY.md`.
