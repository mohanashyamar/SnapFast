// node server/appcheck.test.js — staging acceptance: requests without attestation are rejected.
const assert = require('assert');
const { requireAttestation } = require('./appcheck');
const check = requireAttestation({
  verifyAppCheck: async (t) => { if (t !== 'good-ac') throw new Error('bad'); },
  verifyIdToken: async (t) => { if (t !== 'good-id') throw new Error('bad'); return { uid: 'anon-1' }; },
});
(async () => {
  assert.strictEqual((await check({})).status, 401);
  assert.strictEqual((await check({ 'x-firebase-appcheck': 'forged' })).error, 'invalid_app_check');
  assert.strictEqual((await check({ 'x-firebase-appcheck': 'good-ac' })).error, 'missing_id_token');
  assert.strictEqual((await check({ 'x-firebase-appcheck': 'good-ac', authorization: 'Bearer bad' })).error, 'invalid_id_token');
  const ok = await check({ 'x-firebase-appcheck': 'good-ac', authorization: 'Bearer good-id' });
  assert.ok(ok.ok); assert.strictEqual(ok.uid, 'anon-1');
  console.log('appcheck tests passed (5)');
})().catch((e) => { console.error(e); process.exit(1); });
