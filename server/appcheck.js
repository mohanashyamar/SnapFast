// v0.9.1 groundwork: reject any AI request that lacks a valid Firebase App Check token
// (Play Integrity) and an anonymous Firebase Auth ID token. No AI endpoint exists yet.
// Production wiring: const admin = require('firebase-admin'); admin.initializeApp();
//   requireAttestation({ verifyAppCheck: (t) => admin.appCheck().verifyToken(t),
//                        verifyIdToken: (t) => admin.auth().verifyIdToken(t) })
function requireAttestation({ verifyAppCheck, verifyIdToken }) {
  return async function check(headers) {
    const ac = headers['x-firebase-appcheck'];
    if (!ac) return { ok: false, status: 401, error: 'missing_app_check' };
    try { await verifyAppCheck(ac); } catch (_) { return { ok: false, status: 401, error: 'invalid_app_check' }; }
    const auth = headers['authorization'] || '';
    const m = /^Bearer (.+)$/.exec(auth);
    if (!m) return { ok: false, status: 401, error: 'missing_id_token' };
    try { const t = await verifyIdToken(m[1]); return { ok: true, uid: t.uid }; }
    catch (_) { return { ok: false, status: 401, error: 'invalid_id_token' }; }
  };
}
module.exports = { requireAttestation };
