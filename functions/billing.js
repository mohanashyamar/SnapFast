'use strict';

const crypto = require('crypto');

const PLAY_SCOPE = 'https://www.googleapis.com/auth/androidpublisher';

function b64url(value) {
  const buf = Buffer.isBuffer(value) ? value : Buffer.from(value);
  return buf.toString('base64url');
}

function signRs256(payload, privateKey) {
  const header = b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const body = b64url(JSON.stringify(payload));
  const input = `${header}.${body}`;
  const signature = crypto.sign('RSA-SHA256', Buffer.from(input), privateKey);
  return `${input}.${b64url(signature)}`;
}

function signEs256(payload, privateKey, keyId) {
  const header = b64url(JSON.stringify({ alg: 'ES256', kid: keyId, typ: 'JWT' }));
  const body = b64url(JSON.stringify(payload));
  const input = `${header}.${body}`;
  const signature = crypto.sign('sha256', Buffer.from(input), { key: privateKey, dsaEncoding: 'ieee-p1363' });
  return `${input}.${b64url(signature)}`;
}

function configured(env) {
  const play = env.PLAY_BILLING_JSON && env.PLAY_PACKAGE_NAME;
  const apple = env.APP_STORE_ISSUER_ID && env.APP_STORE_KEY_ID && env.APP_STORE_PRIVATE_KEY && env.APP_STORE_BUNDLE_ID;
  return Boolean(play || apple);
}

function playAccount(env) {
  if (!env.PLAY_BILLING_JSON || !env.PLAY_PACKAGE_NAME) return null;
  const parsed = JSON.parse(env.PLAY_BILLING_JSON);
  if (!parsed.client_email || !parsed.private_key) return null;
  return parsed;
}

async function playAccessToken(account, fetchImpl, nowSec) {
  const assertion = signRs256({
    iss: account.client_email,
    scope: PLAY_SCOPE,
    aud: 'https://oauth2.googleapis.com/token',
    iat: nowSec,
    exp: nowSec + 3600,
  }, account.private_key);
  const res = await fetchImpl('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${assertion}`,
  });
  if (!res.ok) return null;
  const json = await res.json();
  return typeof json.access_token === 'string' ? json.access_token : null;
}

async function verifyPlay({ productId, purchaseToken, env, fetchImpl, now }) {
  const account = playAccount(env);
  if (!account) return { active: false, expiresAt: null, reason: 'unconfigured' };
  const token = await playAccessToken(account, fetchImpl, Math.floor(now / 1000));
  if (!token) return { active: false, expiresAt: null, reason: 'inactive' };
  const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${encodeURIComponent(env.PLAY_PACKAGE_NAME)}/purchases/subscriptionsv2/tokens/${encodeURIComponent(purchaseToken)}`;
  const res = await fetchImpl(url, { headers: { authorization: `Bearer ${token}` } });
  if (!res.ok) return { active: false, expiresAt: null, reason: 'inactive' };
  const json = await res.json();
  const line = Array.isArray(json.lineItems) ? json.lineItems.find((item) => item.productId === productId) || json.lineItems[0] : null;
  const expiry = line && line.expiryTime ? Date.parse(line.expiryTime) : NaN;
  const active = json.subscriptionState === 'SUBSCRIPTION_STATE_ACTIVE' && Number.isFinite(expiry) && expiry > now;
  return { active, expiresAt: Number.isFinite(expiry) ? expiry : null, reason: active ? 'verified' : 'inactive' };
}

async function verifyApple({ purchaseToken, env, fetchImpl, now }) {
  if (!env.APP_STORE_ISSUER_ID || !env.APP_STORE_KEY_ID || !env.APP_STORE_PRIVATE_KEY || !env.APP_STORE_BUNDLE_ID) {
    return { active: false, expiresAt: null, reason: 'unconfigured' };
  }
  const nowSec = Math.floor(now / 1000);
  const assertion = signEs256({
    iss: env.APP_STORE_ISSUER_ID,
    iat: nowSec,
    exp: nowSec + 300,
    aud: 'appstoreconnect-v1',
    bid: env.APP_STORE_BUNDLE_ID,
  }, env.APP_STORE_PRIVATE_KEY, env.APP_STORE_KEY_ID);
  const url = `https://api.storekit.itunes.apple.com/inApps/v1/subscriptions/${encodeURIComponent(purchaseToken)}`;
  const res = await fetchImpl(url, { headers: { authorization: `Bearer ${assertion}` } });
  if (!res.ok) return { active: false, expiresAt: null, reason: 'inactive' };
  const json = await res.json();
  const expires = Number(json.expiresAt);
  const active = json.active === true && Number.isFinite(expires) && expires > now;
  return { active, expiresAt: Number.isFinite(expires) ? expires : null, reason: active ? 'verified' : 'inactive' };
}

async function verifyReceipt({ productId, purchaseToken, platform, env, fetchImpl, now }) {
  const current = env || process.env;
  const http = fetchImpl || fetch;
  const clock = now || Date.now();
  if (!purchaseToken) return { active: false, expiresAt: null, reason: 'invalid' };
  if (!configured(current)) return { active: false, expiresAt: null, reason: 'unconfigured' };
  if (platform === 'ios') return verifyApple({ purchaseToken, env: current, fetchImpl: http, now: clock });
  return verifyPlay({ productId, purchaseToken, env: current, fetchImpl: http, now: clock });
}

module.exports = {
  configured,
  verifyReceipt,
  signRs256,
};
