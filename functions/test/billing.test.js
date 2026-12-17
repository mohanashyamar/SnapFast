'use strict';

const assert = require('node:assert/strict');
const crypto = require('crypto');
const test = require('node:test');
const billing = require('../billing');

const NOW = Date.UTC(2026, 11, 17, 12, 0, 0);

function playEnv() {
  const { privateKey } = crypto.generateKeyPairSync('rsa', { modulusLength: 2048 });
  return {
    PLAY_PACKAGE_NAME: 'com.snapfast.app',
    PLAY_BILLING_JSON: JSON.stringify({
      client_email: 'play@snapfast.iam.gserviceaccount.com',
      private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }),
    }),
  };
}

test('billing stays unconfigured until store credentials exist', async () => {
  assert.equal(billing.configured({}), false);
  const result = await billing.verifyReceipt({
    productId: 'snapfast_premium',
    purchaseToken: 'tok',
    env: {},
    now: NOW,
    fetchImpl: async () => { throw new Error('network'); },
  });
  assert.equal(result.reason, 'unconfigured');
  assert.equal(result.active, false);
});

test('a Play receipt is active only when the publisher API says so', async () => {
  const calls = [];
  const result = await billing.verifyReceipt({
    productId: 'snapfast_premium',
    purchaseToken: 'play-token',
    env: playEnv(),
    now: NOW,
    fetchImpl: async (url) => {
      calls.push(url);
      if (String(url).includes('oauth2.googleapis.com')) {
        return { ok: true, json: async () => ({ access_token: 'ya29.test' }) };
      }
      return {
        ok: true,
        json: async () => ({
          subscriptionState: 'SUBSCRIPTION_STATE_ACTIVE',
          lineItems: [{ productId: 'snapfast_premium', expiryTime: '2026-12-18T12:00:00.000Z' }],
        }),
      };
    },
  });
  assert.equal(result.active, true);
  assert.equal(result.expiresAt, Date.parse('2026-12-18T12:00:00.000Z'));
  assert.equal(calls.length, 2);
  assert.equal(calls[1].includes('play-token'), true);
});
