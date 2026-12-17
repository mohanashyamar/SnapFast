# App Check

SnapFast sends a Firebase App Check token and a Firebase Auth ID token on every vision-proxy call when the build has Firebase configured. Production verifies both. A debug App Check provider is used only for a debug run or the staging flavor.

## In the app

- Release Android uses Play Integrity. The debug provider is used only when `APP_CHECK_DEBUG` is true and the build is a debug run or the staging flavor.
- Release iOS uses App Attest. The same debug-run or staging rule applies to the Apple debug provider.
- `AccountService.visionHeaders` puts the token in `X-Firebase-AppCheck`. A missing token does not block the call on the phone. The proxy decides.

## What you do in Firebase

1. Open App Check for the Firebase project and register the Android app with Play Integrity.
2. Register the iOS app with App Attest.
3. For debug and staging, run the app once, copy the debug token from logcat or the Xcode console, and add it under Manage debug tokens.
4. Do not enforce App Check in the Firebase console for Firestore or Auth until a debug token is registered. Sideloaded staging builds do not pass Play Integrity.

## On the vision proxy

Production wrangler sets `APP_CHECK_MODE=enforce` and `APP_CHECK_VERIFY=true`. `staged` and a header-length check are rejected. Fill `FIREBASE_PROJECT_ID` and `FIREBASE_PROJECT_NUMBER` before deploy. Both tokens are verified (RS256, issuer, audience, expiry). Quota uses the Auth token `sub`, never `X-SnapFast-Uid`.

`GET /health` reports `app_check_note: "jwt"` and `quota: "do"` when the production env is ready. An empty project id keeps `ready` false.
