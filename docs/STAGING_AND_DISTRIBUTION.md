# Staging and Firebase App Distribution

Pre-launch builds install beside production and talk to the **snapfast-staging** Firebase project (project number `392531209614`). Production `com.snapfast.app` is unchanged.

`./gradlew assembleStaging` and `./gradlew testDebugUnitTest` do not need Firebase credentials. Only the upload step does.

## What stays separate

| | Staging | Production |
|---|---|---|
| Firebase project | `snapfast-staging` | Your production project (see `.firebaserc.example`) |
| Package | `com.snapfast.app.staging` | `com.snapfast.app` |
| Launcher label | SnapFast Staging | SnapFast |
| Version name | current `versionName` plus `-staging` | no suffix |
| Billing | `MOCK_BILLING=true` (no Play charge) | release uses real Play Billing |
| App Check | Debug provider. Register the logcat secret before you enforce App Check. | Release uses Play Integrity |
| Signing | Debug keystore (sideload / App Distribution) | Upload keystore, then Play App Signing |

Email/Password, Anonymous, and Google Sign-In are already enabled on `snapfast-staging`, and `firestore.rules` is already deployed there. The watch module still uses `com.snapfast.app` and does not pair with the staging phone app.

## 1. Local setup

Gradle does **not** apply the Google Services plugin. A missing `google-services.json` must not fail CI. The app reads BuildConfig fields from `local.properties` or the environment. `google-services.json` is only a scratch copy of those values.

1. In the [snapfast-staging console](https://console.firebase.google.com/project/snapfast-staging/settings/general), open the Android app whose package is **`com.snapfast.app.staging`** (not `com.snapfast.app`, which is also registered in this project).
2. Download `google-services.json` if you want the values in one file. Keep it outside git. `.gitignore` ignores `google-services.json` anywhere in the tree. A local copy at `app/google-services.json` is fine and is not read by the build.
3. Copy keys from [local.properties.example](../local.properties.example) into `local.properties` (do not replace an existing `sdk.dir` line):

| `google-services.json` (staging app only) | `local.properties` |
|---|---|
| `project_id` | `STAGING_FIREBASE_PROJECT_ID` (`snapfast-staging`) |
| `mobilesdk_app_id` | `STAGING_FIREBASE_APP_ID` and `FIREBASE_STAGING_APP_ID` |
| `api_key` / `current_key` | `STAGING_FIREBASE_API_KEY` |
| Web client ID (Auth → Google, or `client_type` 3) | `STAGING_GOOGLE_WEB_CLIENT_ID` |

A set `STAGING_*` value wins. If it is blank, the staging build falls back to the shared `FIREBASE_*` / `NUTRITION_API_URL` key. If that shared project id is set and is not `snapfast-staging`, Gradle prints a warning. The App Distribution upload task never falls back to `FIREBASE_APP_ID`, because that may be the production app.

Optional: `STAGING_NUTRITION_API_URL` if the staging proxy is not the shared `NUTRITION_API_URL`.

Blank Firebase fields leave Firebase off. The APK still builds.

## 2. SHA-1 / SHA-256 and App Check debug tokens

Google Sign-In rejects the staging app until the signing cert is on the **`com.snapfast.app.staging`** Android app in `snapfast-staging`.

Debug keystore (this is what `assembleStaging` signs with):

```bash
keytool -list -v \
  -alias androiddebugkey \
  -keystore "$HOME/.android/debug.keystore" \
  -storepass android
```

Or, from the repo:

```bash
./gradlew :app:signingReport
```

In Project settings → Your apps → `com.snapfast.app.staging` → Add fingerprint, add **both** SHA-1 and SHA-256. If you later sign staging with another keystore, add that cert too.

App Check on this build type uses the debug provider (`app/src/staging`), same as debug builds. Release keeps Play Integrity.

1. Install the staging APK and open it once with the three `STAGING_FIREBASE_*` values set.
2. Read the secret from logcat: `adb logcat -s DebugAppCheckProvider` (the line says `Enter this debug secret into the allow list`).
3. In the [App Check page](https://console.firebase.google.com/project/snapfast-staging/appcheck) for `snapfast-staging`, open the staging Android app → Manage debug tokens → add that secret.
4. Enforce App Check on Firestore and Auth in **snapfast-staging only** after the token is registered. Sideloaded APKs do not pass Play Integrity. Production enforcement stays in the production project and is unaffected.

## 3. Testers and a pre-launch APK

1. Open [App Distribution](https://console.firebase.google.com/project/snapfast-staging/appdistribution) for `snapfast-staging` and select **`com.snapfast.app.staging`**.
2. Testers & groups → Add group. Set the group alias to `internal-testers` (the default `FIREBASE_TESTER_GROUPS`). Add tester emails.
3. Put `FIREBASE_STAGING_APP_ID` in `local.properties` (the staging app's `mobilesdk_app_id`).

Authenticate one of these ways. Do not commit the JSON.

- Service account with the **Firebase App Distribution Admin** role. Point `FIREBASE_SERVICE_CREDENTIALS` or `GOOGLE_APPLICATION_CREDENTIALS` at the JSON file. The upload task sets `serviceCredentialsFile` only when that file exists.
- Or `npx -y firebase-tools@latest login` and let the plugin use the CLI login.

Release notes: set `RELEASE_NOTES` to a sentence, or `RELEASE_NOTES_FILE` to a text file. If the file exists, it wins. Both can be empty.

Build and upload:

```bash
./gradlew assembleStaging appDistributionUploadStaging
```

The APK is `app/build/outputs/apk/staging/app-staging.apk`.

The same binary via the CLI (after `cp .firebaserc.example .firebaserc`):

```bash
npx -y firebase-tools@latest appdistribution:distribute \
  app/build/outputs/apk/staging/app-staging.apk \
  --project snapfast-staging \
  --app "$FIREBASE_STAGING_APP_ID" \
  --groups "internal-testers" \
  --release-notes "Staging build for device testing"
```

Install beside production:

```bash
adb install -r app/build/outputs/apk/staging/app-staging.apk
```

Testers accept the email invite and install from the App Tester app. The launcher shows **SnapFast Staging**.

## 4. Rules and prod isolation

`firebase.json` points at the repo's `firestore.rules`. Aliases live in `.firebaserc.example` (`default` and `staging` → `snapfast-staging`, `prod` → replace `your-production-project-id`). `.firebaserc` is gitignored.

```bash
cp .firebaserc.example .firebaserc
npx -y firebase-tools@latest deploy --only firestore:rules --project staging
```

`firebase deploy` with no project uses the `default` alias, which is staging, after you copy the example. Deploy to production only with `--project prod` after the prod alias is a real project id.

Check before you ship a staging APK:

- `STAGING_FIREBASE_PROJECT_ID` is `snapfast-staging`, and the app id and API key are from package `com.snapfast.app.staging`.
- `STAGING_GOOGLE_WEB_CLIENT_ID` is the web client of **snapfast-staging**, not production.
- App Check enforcement for staging is the staging project's debug-token list, not production Play Integrity.
- Mock billing is on, so Subscribe does not charge a Play test card.

FileProvider is already suffix-safe. The manifest authority is `${applicationId}.fileprovider`, and the Kotlin call sites use `context.packageName` (the installed id, including `.staging`). Nothing hardcodes `com.snapfast.app.fileprovider`.
