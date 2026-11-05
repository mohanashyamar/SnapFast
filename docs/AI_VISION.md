# SnapFast meal vision

Meal photos are analyzed **online**. **Grok** is the default, through a SnapFast proxy that holds the xAI key. **Gemini** is an optional alternate in Settings. The app does not label meals with ML Kit, and it does not invent a Mixed meal when a photo is not food.

Research and product notes: [AI_VISION_GROK_GEMINI_PLAN.md](AI_VISION_GROK_GEMINI_PLAN.md).

## What the app does

1. Settings default is `analyzer=grok`. Older `on_device` and `cloud` values are read as `grok`. Release builds hide the on-device meal choice. Barcode scanning still uses ML Kit.
2. The first meal photo (camera or gallery, not barcode) asks the user to agree that the photo goes to Grok through SnapFast. Declining leaves the photo on the phone. The choice is stored on the device as `visionConsent` and is not part of backup.
3. The client resizes the JPEG (long edge about 1024 px, quality 80, EXIF stripped) and `POST`s it to `NUTRITION_API_URL` with `"provider":"grok"`.
4. The response must include `is_food`. Non-food, the old Mixed meal numbers (350 g / 500 kcal / P25 / C55 / F18), offline, quota, rate limit, and provider failures return an empty estimate and a message. They never fall back to `FoodDb.default`.
5. If a direct Gemini key is set and Grok times out or returns a server error, the app tries Gemini once. A reject (not food) does not fail over. Release builds clear `GEMINI_API_KEY`, so that path is off unless the user types a key.
6. Low confidence or unknown macros ask the user to check before adding to the journal.

No xAI key is compiled into the APK. `NUTRITION_API_KEY` in `local.properties` is only an optional dev header for the proxy (`X-SnapFast-Key`). The release build type sets that field to empty. A blank `NUTRITION_API_URL` does not fail the Gradle build. The release app then shows "Meal analysis isn't available right now" and does not upload the photo.

## Proxy

Not deployed. There is no live URL in this repo. The deploy steps, secrets, quota, and the App Check gap are in [proxy/vision/README.md](../proxy/vision/README.md). Unit tests mock HTTP. CI does not call xAI.

## Privacy

When someone analyzes a meal photo online, the photo is sent to the SnapFast proxy and then to xAI (Grok). SnapFast does not store the photo. xAI may retain the request for a limited time; the proxy asks for `store: false` and can send the zero-data-retention header. Gemini receives a photo only if that analyzer is selected. See `docs/privacy-policy.md` and `docs/DATA_SAFETY.md`.
