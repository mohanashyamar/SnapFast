# iOS readiness

The Flutter iOS app and the FastingWidget extension already live in `flutter_app/ios`. This note covers what 2.11 adds, and what still has to be done on a Mac.

## Apple Watch companion

Sources:

- `flutter_app/ios/Runner/WatchBridge.swift` is in the Runner target. It uses WatchConnectivity. The phone sends `state` (`fasting` or `eating`), `gentle`, and `sinceMs`. It does not send weight, meals, or photos.
- `flutter_app/ios/SnapFastWatch/` is a minimal SwiftUI watch app: the word Fasting or Eating, and Start or End. When `gentle` is true the face hides the elapsed time. Start and End send `command` back to the phone.

This environment cannot compile watchOS, and the watch folder is not an Xcode target. On a Mac:

1. Open `flutter_app/ios/Runner.xcworkspace`.
2. File → New → Target → watchOS → App. Name it SnapFastWatch. Bundle id `com.snapfast.app.watch`. Companion bundle id `com.snapfast.app`.
3. Replace the generated Swift files with `SnapFastWatchApp.swift` and `FastFace.swift`. Use the checked-in `Info.plist` or copy `WKCompanionAppBundleIdentifier`.
4. Confirm `WatchBridge.register` is called from `AppDelegate.swift`. It is already wired.
5. Turn on the WatchConnectivity capability for both targets. An App Group is not required for this path. The existing widget still wants `group.com.snapfast.app`, which needs an Apple Developer account.

The watch app cannot be built or installed from this repository run.

## Still yours

- Apple Developer account, signing, and the App Group `group.com.snapfast.app` for the home widget.
- A paired watch to try Start and End.
- The Android Wear OS tile is a separate module. See `docs/WEAR.md`.
