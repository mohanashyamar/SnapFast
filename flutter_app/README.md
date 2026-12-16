# SnapFast Flutter

Android and iOS app for gentle fasting and meal snaps. The Kotlin app in `app/` is unchanged.

```
cd flutter_app
flutter analyze
flutter test
flutter build apk --flavor staging --release --dart-define-from-file=defines.json
```

`defines.json` is local and untracked. It may set `FIREBASE_PROJECT_ID`, `FIREBASE_APP_ID`, `FIREBASE_API_KEY`, `FIREBASE_MESSAGING_SENDER_ID`, `NUTRITION_API_URL`, and `GOOGLE_WEB_CLIENT_ID`. Without Firebase values the app stays signed out. The vision URL defaults to the public Worker.

Staging application id: `com.snapfast.app.staging`. Version name: `2.35.0-staging`. Release signing reads `SNAPFAST_KEYSTORE`, `SNAPFAST_STORE_PASSWORD`, `SNAPFAST_KEY_ALIAS`, and `SNAPFAST_KEY_PASSWORD` from the environment.
