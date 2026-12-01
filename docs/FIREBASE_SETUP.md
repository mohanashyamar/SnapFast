# Firebase setup (optional account and cloud safe copy)

Production setup for `com.snapfast.app`. Pre-launch device testing uses a different Firebase project and package. See [STAGING_AND_DISTRIBUTION.md](STAGING_AND_DISTRIBUTION.md).

The account card stays **hidden** until these values exist. Without them the app builds and works fully signed out.
All values go in `local.properties` (gitignored). Never commit them.

## 1. Project and Android app
1. Create a project at https://console.firebase.google.com (Analytics optional).
2. Add an Android app with package `com.snapfast.app`.
3. Add SHA-1 and SHA-256 fingerprints for the debug key and the release key:
   `keytool -list -v -keystore /home/box/snapfast-keys/<release>.jks` and `./gradlew signingReport`.
   (Add the Play App Signing key too if you later ship through Play.)
4. From the app settings, copy into `local.properties`:
```
FIREBASE_APP_ID=1:...:android:...
FIREBASE_API_KEY=AIza...
FIREBASE_PROJECT_ID=your-project-id
GOOGLE_WEB_CLIENT_ID=....apps.googleusercontent.com   # Auth > Sign-in method > Google > Web SDK configuration
AUTH_MICROSOFT=false    # true only after step 3
AUTH_APPLE=false        # true only after step 4
```

## 2. Google and Email/Password
Authentication > Sign-in method: enable **Google** (copy its Web client ID, above) and **Email/Password**.
Set a support email, and customise the password-reset email template if wanted.

## 3. Microsoft (optional)
1. In the Azure portal: Microsoft Entra ID > App registrations > New registration.
   - Supported accounts: "Accounts in any organizational directory and personal Microsoft accounts".
   - Redirect URI (Web): `https://<project-id>.firebaseapp.com/__/auth/handler`.
2. Certificates & secrets > New client secret. Copy the **value** (it is shown once).
3. In Firebase: Sign-in method > Microsoft > enable, paste the Application (client) ID and secret.
4. Set `AUTH_MICROSOFT=true`. Note that the secret expires (put a renewal reminder in your calendar).

## 4. Apple (optional, needs the paid Apple Developer Program)
1. Certificates, Identifiers & Profiles > Identifiers: an App ID with **Sign in with Apple** enabled.
2. Identifiers > **Services ID** (for example `com.snapfast.app.signin`). Enable Sign in with Apple, configure:
   domain `<project-id>.firebaseapp.com`, return URL `https://<project-id>.firebaseapp.com/__/auth/handler`.
3. Keys > new key with Sign in with Apple. Download the `.p8` once and note the **Key ID**. Keep the key outside the repo (e.g. /home/box/snapfast-keys/).
4. In Firebase: Sign-in method > Apple > enable. Enter the Services ID, Apple Team ID, Key ID and the .p8 contents.
5. Set `AUTH_APPLE=true`. On Android, Apple sign-in opens a browser tab.

## 5. Firestore and rules
1. Firestore Database > Create (production mode, region close to users, e.g. `me-central2` or `europe-west`).
2. Deploy the strict owner-only rules from the repo:
```
npm i -g firebase-tools && firebase login
firebase use <project-id>
firebase deploy --only firestore:rules
```
Data layout: `users/{uid}/backup/meta` (parts, updatedAt, v) and `users/{uid}/chunks/{i}` (encrypted bytes). Anything else is denied.

## 6. Hardening and policy
- App Check: register Play Integrity (and the debug provider for testing), then enforce it for Firestore and Auth.
- Authorized domains: keep only `<project-id>.firebaseapp.com` and any of your own.
- Update the privacy policy and the Play Data safety form: email address (account), and an encrypted backup that the user can delete in the app ("Delete my account and online copy"). We cannot read the backup or recover the passphrase.

## 7. Build
`./gradlew assembleRelease` reads the values above. Check that the "Your account (optional)" card appears at the top of Me > Settings.
