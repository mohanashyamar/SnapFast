# SnapFast meal vision

Meal photos are analyzed **online**. **Grok** is the default, through a SnapFast proxy that holds the xAI key. **Gemini** is an optional alternate in Settings. The app does not label meals with ML Kit, and it does not invent a Mixed meal when a photo is not food.

Research and product notes: [AI_VISION_GROK_GEMINI_PLAN.md](AI_VISION_GROK_GEMINI_PLAN.md).

## What the app does

1. Settings default is `analyzer=grok`. Older `on_device` and `cloud` values are read as `grok`. Release builds hide the on-device meal choice. Barcode scanning still uses ML Kit.
2. The first meal photo (camera or gallery, not barcode) asks the user to agree that the photo goes to Grok through SnapFast. Declining leaves the photo on the phone. The choice is stored on the device as `visionConsent` and is not part of backup.
3. The client applies EXIF orientation, then resizes the JPEG (long edge at most 1024 px, quality 80, under 900 KB, EXIF dropped so location is not uploaded) and `POST`s it to `NUTRITION_API_URL` with `"provider":"grok"`. A blur, dark, or glare check runs on the phone before that request. The user can retake or continue. A dish or portion hint from the camera screen is sent with the photo.
4. The response must include `is_food`. Non-food, the old Mixed meal numbers (350 g / 500 kcal / P25 / C55 / F18), offline, quota, rate limit, and provider failures return an empty estimate and a message. They never fall back to `FoodDb.default`. A free daily scan is counted only after a successful food result, on the phone and in the Worker. A timeout or HTTP 5xx is retried once. Dish macros from the model are kept unless the English name is an exact match in the dish database. Extra oil is not added until the user picks an amount. Up to 8 items are kept.
5. If a direct Gemini key is set and Grok times out or returns a server error, the app tries Gemini once. A reject (not food) does not fail over. Release builds clear `GEMINI_API_KEY`, so that path is off unless the user types a key.
6. Low confidence or unknown macros ask the user to check before adding to the journal.

No xAI key is compiled into the APK. `NUTRITION_API_KEY` in `local.properties` is only an optional dev header for the proxy (`X-SnapFast-Key`). The release build type sets that field to empty. A blank `NUTRITION_API_URL` does not fail the Gradle build. The release app then shows "Meal analysis isn't available right now" and does not upload the photo.

## Proxy

A Worker has been deployed at `https://snapfast-vision.snapfast-mohanashyam.workers.dev`. Production now requires verified App Check and Auth tokens and a Durable Object quota. `XAI_ZDR` stays false until the xAI account enables zero-data retention, so the provider may keep a meal photo for about 30 days. This repository does not bake that URL into the app. A release build needs `NUTRITION_API_URL` set at build time. The entry module exports `default.fetch` and `VisionQuota`.

The 8-item prompt and success-only daily quota in this tree take effect after the Worker is redeployed. Until then the live host still runs the previous script. Deploy steps, secrets, and the App Check gap are in [proxy/vision/README.md](../proxy/vision/README.md). Unit tests mock HTTP. CI does not call xAI.

## Privacy

When someone analyzes a meal photo online, the photo is sent to the SnapFast proxy and then to xAI (Grok). SnapFast does not store the photo. xAI may retain the request for a limited time; the proxy asks for `store: false` and can send the zero-data-retention header. Gemini receives a photo only if that analyzer is selected. See `docs/privacy-policy.md` and `docs/DATA_SAFETY.md`.
