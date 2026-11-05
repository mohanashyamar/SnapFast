# Gemini (optional alternate)

Grok is the default meal analyzer. Gemini is the optional choice in Settings.

- End users do not need a key. When `NUTRITION_API_URL` points at the SnapFast vision proxy, choosing Gemini sends `provider=gemini`. The Google key stays on the server (`GEMINI_API_KEY`). See [proxy/vision/README.md](../proxy/vision/README.md) and [AI_VISION.md](AI_VISION.md).
- Advanced: a personal key in Settings, or `GEMINI_API_KEY` in `local.properties` for a dev build, calls Google directly from the phone. The key stays on the device. Do not ship a production APK with an embedded Google key.
- Default model id: `gemini-3.1-flash-lite` (override with `GEMINI_MODEL`). Use a paid key for meal photos.
- The same JSON contract as Grok applies (`is_food`, reject, review). A Gemini miss does **not** fall back to on-device labeling or Mixed meal.

Full plan: [AI_VISION_GROK_GEMINI_PLAN.md](AI_VISION_GROK_GEMINI_PLAN.md).
