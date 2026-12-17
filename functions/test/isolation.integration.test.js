'use strict';

const assert = require('node:assert/strict');
const test = require('node:test');
const admin = require('firebase-admin');
const companion = require('../companion');

const PROJECT = 'snapfast-rules';
const NOW = Date.UTC(2026, 11, 16, 18, 0, 0);

function requestFor(uid, text) {
  return {
    auth: { uid, token: { exp: Math.floor(NOW / 1000) + 3600 } },
    app: { appId: 'snapfast' },
    data: { text, uid: 'someone-else' },
  };
}

test('55 parallel users stay isolated', async () => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST, 'FIRESTORE_EMULATOR_HOST is required');
  if (!admin.apps.length) admin.initializeApp({ projectId: PROJECT });
  const db = admin.firestore();
  const count = 55;
  const uids = Array.from({ length: count }, (_, i) => `user-${i}`);
  await Promise.all(uids.map(async (uid) => {
    const food = `marker-${uid}-food`;
    await db.collection('users').doc(uid).collection('profile').doc('self').set({
      gentle: false,
      faith: false,
      veg: true,
      pregnant: false,
      age: 30,
      protocolId: '16:8',
    });
    await db.collection('users').doc(uid).collection('meals').doc('m1').set({ name: food, timestamp: NOW - 1000 });
  }));

  const seen = [];
  const complete = async ({ context }) => {
    const names = context.meals.map((meal) => meal.name);
    seen.push(names);
    return JSON.stringify({ answer: `You ate ${names[0]}.`, topic: 'food' });
  };

  const results = await Promise.all(uids.map((uid) => companion.handleCompanion(
    requestFor(uid, 'What did I eat?'),
    { db, now: () => NOW, complete },
  )));

  assert.equal(results.length, count);
  assert.equal(seen.length, count);
  const foods = new Set();
  for (let i = 0; i < count; i += 1) {
    const uid = uids[i];
    const food = `marker-${uid}-food`;
    assert.equal(results[i].answer, `You ate ${food}.`);
    const names = seen.find((row) => row.length === 1 && row[0] === food);
    assert.ok(names, `missing context for ${food}`);
    foods.add(food);
    for (const other of uids) {
      if (other === uid) continue;
      assert.equal(results[i].answer.includes(`marker-${other}-food`), false);
    }
  }
  assert.equal(foods.size, count);

  await Promise.all(uids.map((uid) => companion.purgeUser(db, uid)));
});
