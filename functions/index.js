'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');
const companion = require('./companion');

if (!admin.apps.length) admin.initializeApp();

function mapError(error) {
  if (error && error.code === 'unauthenticated') throw new HttpsError('unauthenticated', 'Sign in required.');
  if (error && error.code === 'failed-precondition') throw new HttpsError('failed-precondition', 'App Check required.');
  throw new HttpsError('internal', 'Unavailable.');
}

function db() {
  return admin.firestore();
}

exports.companion = onCall({ enforceAppCheck: true, region: 'us-central1' }, async (request) => {
  try {
    return await companion.handleCompanion(request, { db: db(), complete: companion.geminiComplete });
  } catch (error) {
    mapError(error);
  }
});

exports.purgeCompanion = onCall({ enforceAppCheck: true, region: 'us-central1' }, async (request) => {
  try {
    companion.assertRequest(request, Date.now());
    await companion.purgeUser(db(), request.auth.uid);
    return { purged: true };
  } catch (error) {
    mapError(error);
  }
});

exports.clearCompanion = onCall({ enforceAppCheck: true, region: 'us-central1' }, async (request) => {
  try {
    companion.assertRequest(request, Date.now());
    await companion.clearHistory(db(), request.auth.uid);
    return { cleared: true };
  } catch (error) {
    mapError(error);
  }
});

exports.createMergeToken = onCall({ enforceAppCheck: true, region: 'us-central1' }, async (request) => {
  try {
    return await companion.createMergeToken(request, { db: db() });
  } catch (error) {
    mapError(error);
  }
});

exports.mergeCompanion = onCall({ enforceAppCheck: true, region: 'us-central1' }, async (request) => {
  try {
    return await companion.mergeCompanion(request, { db: db() });
  } catch (error) {
    mapError(error);
  }
});
