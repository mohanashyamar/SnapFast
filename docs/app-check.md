# App Check

SnapFast sends a Firebase App Check token on every vision-proxy call when the build has Firebase configured. Verification on the proxy is optional and off by default, so a deploy does not start rejecting requests until you flip the flag.

## In the app

- Release Android uses Play Integrity. Debug and staging builds use the debug provider when `APP_CHECK_DEBUG` is true.
- Release iOS uses App Attest. Debug builds use the Apple debug provider.
- `AccountService.visionHeaders` puts the token in `X-Firebase-AppCheck`. A missing token does not block the call on the phone. The proxy decides.

## What you do in Firebase

1. Open App Check for the Firebase project and register the Android app with Play Integrity.
2. Register the iOS app with App Attest.
3. For debug and staging, run the app once, copy the debug token from logcat or the Xcode console, and add it under Manage debug tokens.
4. Do not enforce App Check in the Firebase console for Firestore or Auth until a debug token is registered. Sideloaded staging builds do not pass Play Integrity.

## On the vision proxy

The Worker accepts requests today with `APP_CHECK_MODE=staged`. That mode does not require a token.

| Variable | Default | Effect |
| --- | --- | --- |
| `APP_CHECK_MODE` | `staged` in production wrangler vars | `enforce` requires a token header. Without the verify flag it only checks that the header looks non-empty. |
| `APP_CHECK_VERIFY` | unset, treated as off | `true` verifies the JWT against Google's App Check JWKS. Bad or missing tokens get HTTP 401. |
| `FIREBASE_PROJECT_NUMBER` | unset | Required only when `APP_CHECK_VERIFY=true`. This is the numeric project id, not the project slug. |

Leave `APP_CHECK_VERIFY` unset until Play Integrity and the debug tokens work. Then set both `APP_CHECK_VERIFY=true` and `FIREBASE_PROJECT_NUMBER` and redeploy. `GET /health` reports `app_check_verify` and `app_check_note: "jwt"` when the flag is on.

The phone already sends the header. Flipping the flag does not need an app update, as long as the installed build was configured with Firebase.
