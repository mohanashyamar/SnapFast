// SnapFast purchase-verification sample server (outline — harden before production).
// POST /verify {packageName, productId, purchaseToken} -> {active, expiryTimeMillis, state}
// Requires a Google Cloud service account linked in Play Console (Users & permissions)
// with "View financial data" + "Manage orders and subscriptions". Set
// GOOGLE_APPLICATION_CREDENTIALS=/path/key.json and ALLOWED_PACKAGE=com.snapfast.app.
const http = require('http');
const { google } = require('googleapis');

const PORT = process.env.PORT || 8080;
const ALLOWED_PACKAGE = process.env.ALLOWED_PACKAGE || 'com.snapfast.app';
const ALLOWED_PRODUCTS = new Set(['snapfast_premium']);

const auth = new google.auth.GoogleAuth({ scopes: ['https://www.googleapis.com/auth/androidpublisher'] });
const publisher = google.androidpublisher({ version: 'v3', auth });

async function verify({ packageName, productId, purchaseToken }) {
  if (packageName !== ALLOWED_PACKAGE || !ALLOWED_PRODUCTS.has(productId) || typeof purchaseToken !== 'string') {
    return { status: 400, body: { active: false, error: 'bad_request' } };
  }
  const { data } = await publisher.purchases.subscriptionsv2.get({ packageName, token: purchaseToken });
  const item = (data.lineItems || []).find((li) => li.productId === productId);
  const expiry = item && item.expiryTime ? Date.parse(item.expiryTime) : 0;
  const activeStates = ['SUBSCRIPTION_STATE_ACTIVE', 'SUBSCRIPTION_STATE_IN_GRACE_PERIOD'];
  const active = activeStates.includes(data.subscriptionState) && expiry > Date.now();
  // TODO production: persist {purchaseToken, linkedPurchaseToken, expiry} per user; acknowledge
  // server-side via purchases.subscriptions.acknowledge if the client did not; handle RTDN.
  return { status: 200, body: { active, expiryTimeMillis: expiry, state: data.subscriptionState } };
}

http.createServer((req, res) => {
  const send = (status, body) => { res.writeHead(status, { 'Content-Type': 'application/json' }); res.end(JSON.stringify(body)); };
  if (req.method === 'POST' && req.url === '/verify') {
    let raw = '';
    req.on('data', (c) => { raw += c; if (raw.length > 10_000) req.destroy(); });
    req.on('end', async () => {
      try { const r = await verify(JSON.parse(raw)); send(r.status, r.body); }
      catch (e) { console.error(e.message); send(502, { active: false, error: 'verification_failed' }); }
    });
  } else if (req.method === 'POST' && req.url === '/rtdn') {
    // Real-time developer notifications via Pub/Sub push: decode message.data (base64) and
    // re-fetch the subscription with subscriptionsv2.get to update stored entitlement.
    send(204, {});
  } else send(404, { error: 'not_found' });
}).listen(PORT, () => console.log(`verify server on :${PORT}`));
