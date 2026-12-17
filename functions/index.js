'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const admin = require('firebase-admin');
const companion = require('./companion');
const billing = require('./billing');

if (!admin.apps.length) admin.initializeApp();

const geminiKey = defineSecret('GEMINI_API_KEY');

const callable = {
  enforceAppCheck: true,
  region: 'us-central1',
  maxInstances: 10,
  concurrency: 20,
};

function mapError(error) {
  if (error && error.code === 'unauthenticated') throw new HttpsError('unauthenticated', 'Sign in required.');
  if (error && error.code === 'failed-precondition') throw new HttpsError('failed-precondition', 'App Check required.');
  if (error && error.code === 'recent-login') throw new HttpsError('failed-precondition', 'Sign in again before deleting the account.');
  throw new HttpsError('internal', 'Unavailable.');
}

function db() {
  return admin.firestore();
}

function billingConfigured() {
  return billing.configured(process.env);
}

exports.companion = onCall({ ...callable, secrets: [geminiKey] }, async (request) => {
  try {
    const key = geminiKey.value();
    return await companion.handleCompanion(request, {
      db: db(),
      complete: (input) => companion.geminiComplete({ ...input, apiKey: key || process.env.GEMINI_API_KEY }),
    });
  } catch (error) {
    mapError(error);
  }
});

exports.purgeCompanion = onCall(callable, async (request) => {
  try {
    companion.assertRequest(request, Date.now());
    await companion.purgeUser(db(), request.auth.uid);
    return { purged: true };
  } catch (error) {
    mapError(error);
  }
});

exports.clearCompanion = onCall(callable, async (request) => {
  try {
    companion.assertRequest(request, Date.now());
    await companion.clearHistory(db(), request.auth.uid);
    return { cleared: true };
  } catch (error) {
    mapError(error);
  }
});

exports.createMergeToken = onCall(callable, async (request) => {
  try {
    return await companion.createMergeToken(request, {
      db: db(),
      timestamp: (ms) => admin.firestore.Timestamp.fromMillis(ms),
    });
  } catch (error) {
    mapError(error);
  }
});

exports.mergeCompanion = onCall(callable, async (request) => {
  try {
    return await companion.mergeCompanion(request, { db: db() });
  } catch (error) {
    mapError(error);
  }
});

exports.deleteAccount = onCall(callable, async (request) => {
  try {
    return await companion.deleteAccount(request, {
      db: db(),
      deleteAuth: (uid) => admin.auth().deleteUser(uid),
    });
  } catch (error) {
    mapError(error);
  }
});

exports.verifyEntitlement = onCall(callable, async (request) => {
  try {
    return await companion.verifyEntitlement(request, {
      db: db(),
      billingConfigured: billingConfigured(),
      verifyReceipt: (input) => billing.verifyReceipt({ ...input, platform: input.platform || 'android', env: process.env }),
    });
  } catch (error) {
    mapError(error);
  }
});
