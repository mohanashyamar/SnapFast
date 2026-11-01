# Wear OS tile and complication (0.7)

Module `:wear` (applicationId `com.snapfast.app`, minSdk 30, versionCode 80008, same signing key as the phone app, which the Data Layer requires).

- **Phone → watch**: on every settings change the phone pushes a DataItem at `/snapfast/fast` (`WearSync`). It carries active fast start, target hours, protocol fast hours, eating-window start, protocol and timestamp. Nothing else (no meals or health data) is sent.
- **Watch**: `FastDataListener` stores the state and asks the tile and complication to refresh.
  - `FastTileService` shows a circular progress ring with time left / "Eating window" (ProtoLayout, EdgeContentLayout).
  - `FastComplicationService` shows RANGED_VALUE (progress 0–1) and SHORT_TEXT (e.g. "3:20").
- The watch app works out progress locally from the stored state (`FastState.progress`), so the tile stays correct between syncs. Unit tests: 2 (`FastStateTest`).

Publishing: upload the wear APK/AAB as a Wear OS form-factor release in the same Play listing.
