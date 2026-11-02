# SnapFast purchase-verification backend (sample outline)

This is a minimal Node.js sample. It is **not production-ready**: there is no auth between app and server, no database, no rate limiting, and no RTDN handling beyond a stub.

## Contract used by the app (`HttpPurchaseVerifier`)
`POST {VERIFY_URL}` with `Content-Type: application/json`
```json
{ "packageName": "com.snapfast.app", "productId": "snapfast_premium", "purchaseToken": "<token from Play>" }
```
Response `200`:
```json
{ "active": true, "expiryTimeMillis": 1767225600000, "state": "SUBSCRIPTION_STATE_ACTIVE" }
```
The app unlocks Premium only when `active == true`. Any non-200 response or network error is treated as **not verified**. Purchases still in a trial count as `SUBSCRIPTION_STATE_ACTIVE`.

Set `VERIFY_URL=https://your-host/verify` in `local.properties` (or as an env var) before building. If it is blank, the app trusts the Play client result (`ClientTrustVerifier`).

## Run
```bash
npm install
GOOGLE_APPLICATION_CREDENTIALS=./service-account.json ALLOWED_PACKAGE=com.snapfast.app npm start
```
The service account must be invited in **Play Console → Users and permissions** with access to orders and subscriptions. It uses the Android Publisher API `purchases.subscriptionsv2.get`.

## Before production
- Authenticate the app user (for example Firebase Auth ID token or Play Integrity) and bind tokens to accounts.
- Store tokens, handle `linkedPurchaseToken` on upgrades, and process Real-time Developer Notifications (Pub/Sub → `/rtdn`).
- Serve only over HTTPS.

## App Check + anonymous auth (0.9.1)
`appcheck.js` exports `requireAttestation({ verifyAppCheck, verifyIdToken })`. It is Express-style middleware that returns 401 unless the request has a valid `X-Firebase-AppCheck` header and an `Authorization: Bearer <Firebase ID token>`. Wire it to `firebase-admin`:
`requireAttestation({ verifyAppCheck: t => admin.appCheck().verifyToken(t), verifyIdToken: t => admin.auth().verifyIdToken(t) })`. Run the test with `node appcheck.test.js`.
