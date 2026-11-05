# SnapFast v1.3 UI upgrade plan (plan only, no code changes)
Effort is in focused dev-days, estimated.

| P | Item | What | Effort |
|---|---|---|---|
|1| Simpler first run | 3 steps, big buttons, plain words, "Just start" skip, sensible defaults | 1–1.5 d |
|2| Live in-app camera | CameraX preview, soft frame guide, one big shutter, gallery pick, permission fallback | 2–3 d |
|3| Sourced images | About 12 photos per IMAGE_SOURCING_PLAN.md, WebP, Credits screen from credits.json | 1–1.5 d (after sourcing) |
|4| Image share card | Compose → bitmap of streak or fast + photo background, share intent, no personal health data by default | 1.5 d |
|5| Glassy dark mode | Dark palette, frosted cards (blur on API 31+, translucent fallback on 26–30), photo scrims | 2 d |
|6| Plant-growth gamification | A plant that grows with streaks; gentle, never guilt-based; **off for faith fasting** (no points or streaks) | 2–3 d |
|7| Soft sounds and haptics | Optional and off by default for sound; light haptics on log and finish; respect silent mode | 0.5–1 d |
|8| Per-item food outline | Needs per-item segmentation from detection (on-device model or API masks), then tap-to-highlight; fall back to a box outline | 3–5 d (model-dependent, riskiest) |
|9| Real-device check | See the checklist below | 1 d |

**Suggested order:** 1 → 2 → 3 → 4 → 5 → 7 → 6 → 8 → 9. About 15–20 dev-days in total.

## Real-device checklist
- [ ] Android 8, 10, 13 and 15 or later; small (5") and large phones; one low-end device
- [ ] Font scale 1.3–2.0, TalkBack labels, 48 dp touch targets, contrast in light and dark
- [ ] Scrolling and animation at 60 fps (no jank, checked in the Macrobenchmark/Profiler)
- [ ] Camera permission denied and allowed; rotation; low light
- [ ] Notifications and fast timer under Doze; battery saver
- [ ] Share card renders correctly in WhatsApp, Instagram and Gallery
- [ ] Haptics and sounds respect the system settings
- [ ] APK size (currently about 73 MB; aim to cut it with R8, resource shrinking and an AAB)
