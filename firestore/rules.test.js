const fs = require('fs');
const path = require('path');
const assert = require('node:assert/strict');
const test = require('node:test');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  writeBatch,
  collection,
  getDocs,
  serverTimestamp,
  increment,
} = require('firebase/firestore');

const rules = fs.readFileSync(path.join(__dirname, '..', 'firestore.rules'), 'utf8');
const CODE = 'ABCDEFGHJKLMNPQRSTUV';
let env;

function soon() {
  return new Date(Date.now() + 3 * 24 * 60 * 60 * 1000);
}

function context(uid, provider) {
  return env.authenticatedContext(uid, { firebase: { sign_in_provider: provider } });
}

async function openCircle(uid) {
  const db = context(uid, 'anonymous').firestore();
  const batch = writeBatch(db);
  batch.set(doc(db, 'circles/c1'), {
    ownerUid: uid,
    name: 'A circle',
    inviteCode: CODE,
    memberCount: 1,
  });
  batch.set(doc(db, 'invites/' + CODE), { circleId: 'c1', ownerUid: uid, expiresAt: soon(), uses: 0 });
  batch.set(doc(db, 'circles/c1/members/' + uid), { uid, name: 'A member' });
  batch.set(doc(db, 'circles/c1/pulses/' + uid), { share: 'off', status: 'quiet' });
  batch.set(doc(db, 'memberships/' + uid), { circleId: 'c1' });
  await batch.commit();
  return db;
}

test.before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'snapfast-rules',
    firestore: { rules },
  });
});

test.after(async () => {
  await env.cleanup();
});

test.beforeEach(async () => {
  await env.clearFirestore();
});

test('a stranger cannot read a circle and an anonymous user cannot read a backup', async () => {
  await openCircle('alice');
  const stranger = context('erin', 'anonymous').firestore();
  await assertFails(getDoc(doc(stranger, 'circles/c1')));
  const anon = context('alice', 'anonymous').firestore();
  await assertFails(getDoc(doc(anon, 'users/alice/backup/meta')));
  const email = context('bob', 'password').firestore();
  await assertSucceeds(setDoc(doc(email, 'users/bob/backup/meta'), { parts: 1, updatedAt: new Date(), v: 1 }));
  await assertFails(getDoc(doc(email, 'users/alice/backup/meta')));
});

test('a member cannot publish weight, meals, or a status they did not choose', async () => {
  const db = await openCircle('alice');
  await assertFails(setDoc(doc(db, 'circles/c1/pulses/alice'), { share: 'fasting', status: 'fasting', weight: 70 }));
  await assertFails(setDoc(doc(db, 'circles/c1/pulses/alice'), { share: 'fasting', status: 'finished' }));
  await assertSucceeds(updateDoc(doc(db, 'circles/c1/pulses/alice'), { share: 'fasting', status: 'fasting' }));
});

function cheerBatch(db, id, { extra = {}, count = 1, to = 'erin' } = {}) {
  const batch = writeBatch(db);
  batch.set(doc(db, 'circles/c1/cheers/' + id), {
    fromUid: 'alice',
    toUid: to,
    kind: 'cheer',
    ...extra,
  });
  const rate = doc(db, 'circles/c1/rates/alice');
  if (count === 1) batch.set(rate, { count: 1, window: serverTimestamp() });
  else batch.update(rate, { count });
  return batch.commit();
}

test('a cheer is only a cheer, and invites cannot be listed', async () => {
  const alice = await openCircle('alice');
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'circles/c1/members/erin'), { uid: 'erin', name: 'Erin' });
  });
  await assertFails(setDoc(doc(alice, 'circles/c1/cheers/one'), { fromUid: 'alice', toUid: 'erin', kind: 'cheer', count: 3 }));
  await assertFails(setDoc(doc(alice, 'circles/c1/cheers/bare'), { fromUid: 'alice', toUid: 'erin', kind: 'cheer' }));
  await assertSucceeds(cheerBatch(alice, 'one'));
  await assertFails(getDocs(collection(alice, 'invites')));
  const erin = context('erin', 'anonymous').firestore();
  await assertFails(getDoc(doc(erin, 'invites/' + CODE)));
  await assertFails(getDoc(doc(alice, 'invites/' + CODE)));
  const sam = context('sam', 'anonymous').firestore();
  await assertFails(setDoc(doc(sam, 'circles/c1/reports/r1'), { fromUid: 'sam', targetUid: 'alice', note: 'A report' }));
});

test('a full circle refuses another person and a long report is refused', async () => {
  const alice = await openCircle('alice');
  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'circles/c1'), { memberCount: 12 });
  });
  const next = context('zoe', 'anonymous').firestore();
  const batch = writeBatch(next);
  batch.update(doc(next, 'circles/c1'), { memberCount: 13 });
  batch.set(doc(next, 'circles/c1/members/zoe'), { uid: 'zoe', name: 'Zoe' });
  batch.set(doc(next, 'circles/c1/pulses/zoe'), { share: 'off', status: 'quiet' });
  batch.set(doc(next, 'memberships/zoe'), { circleId: 'c1' });
  await assertFails(batch.commit());
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'circles/c1/members/erin'), { uid: 'erin', name: 'Erin' });
  });
  await assertFails(setDoc(doc(alice, 'circles/c1/reports/long'), {
    fromUid: 'alice',
    targetUid: 'erin',
    note: 'x'.repeat(141),
  }));
  await assertFails(setDoc(doc(alice, 'circles/c1/reports/stranger'), {
    fromUid: 'alice',
    targetUid: 'zoe',
    note: 'Not a member',
  }));
  const report = writeBatch(alice);
  report.set(doc(alice, 'circles/c1/reports/ok'), {
    fromUid: 'alice',
    targetUid: 'erin',
    note: 'A short report',
  });
  report.set(doc(alice, 'circles/c1/rates/alice'), { count: 1, window: serverTimestamp() });
  await assertSucceeds(report.commit());
  await assertFails(getDoc(doc(next, 'circles/c1/reports/ok')));
});

test('a block hides a pulse and someone else cannot delete a membership', async () => {
  const alice = await openCircle('alice');
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'circles/c1/members/erin'), { uid: 'erin', name: 'Erin' });
  });
  await assertSucceeds(setDoc(doc(alice, 'blocks/alice/targets/erin'), { uid: 'erin' }));
  const erin = context('erin', 'anonymous').firestore();
  await assertFails(getDoc(doc(erin, 'circles/c1/pulses/alice')));
  await assertFails(deleteDoc(doc(erin, 'memberships/alice')));
  await assertSucceeds(deleteDoc(doc(alice, 'memberships/alice')));
});

test('a note stays short and kind, and a stranger cannot read another circle', async () => {
  const alice = await openCircle('alice');
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'circles/c1/members/erin'), { uid: 'erin', name: 'Erin' });
    await setDoc(doc(db, 'circles/c2'), { ownerUid: 'erin', name: 'Other', inviteCode: 'ZZZZZZZZ', memberCount: 1 });
    await setDoc(doc(db, 'circles/c2/members/erin'), { uid: 'erin', name: 'Erin' });
    await setDoc(doc(db, 'circles/c2/cheers/hidden'), { fromUid: 'erin', toUid: 'sam', kind: 'cheer' });
  });
  await assertFails(cheerBatch(alice, 'long', { extra: { note: 'x'.repeat(81) } }));
  await assertFails(cheerBatch(alice, 'rude', { extra: { note: 'oh fuck' } }));
  await assertFails(cheerBatch(alice, 'rank', { extra: { phrase: 'rank' } }));
  await assertFails(cheerBatch(alice, 'emoji', { extra: { reaction: '🔥' } }));
  await assertSucceeds(cheerBatch(alice, 'kind', { extra: { phrase: 'here', reaction: 'warm', note: 'x'.repeat(80) } }));
  await assertFails(getDoc(doc(alice, 'circles/c2')));
  await assertFails(getDoc(doc(alice, 'circles/c2/cheers/hidden')));
  await assertFails(getDocs(collection(alice, 'circles')));
  const sam = context('sam', 'anonymous').firestore();
  await assertFails(getDocs(collection(sam, 'circles/c1/cheers')));
});

test('twelve cheers in a window are enough', async () => {
  const alice = await openCircle('alice');
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'circles/c1/members/erin'), { uid: 'erin', name: 'Erin' });
  });
  await assertSucceeds(cheerBatch(alice, 'c1', { count: 1 }));
  for (let n = 2; n <= 12; n++) {
    await assertSucceeds(cheerBatch(alice, 'c' + n, { count: n }));
  }
  await assertFails(cheerBatch(alice, 'c13', { count: 13 }));
});

function redeem(db, uid, { uses = increment(1), memberCount = increment(1), hold = { count: 1, window: serverTimestamp() }, holdMerge = false } = {}) {
  const batch = writeBatch(db);
  batch.update(doc(db, 'circles/c1'), { memberCount });
  batch.set(doc(db, 'circles/c1/members/' + uid), { uid, name: 'A member' });
  batch.set(doc(db, 'circles/c1/pulses/' + uid), { share: 'off', status: 'quiet' });
  batch.set(doc(db, 'memberships/' + uid), { circleId: 'c1' });
  batch.update(doc(db, 'invites/' + CODE), { uses });
  if (holdMerge) batch.update(doc(db, 'inviteHolds/' + uid), hold);
  else batch.set(doc(db, 'inviteHolds/' + uid), hold);
  return batch.commit();
}

test('a code is redeemed without reading the invite, then it expires or runs out', async () => {
  await openCircle('alice');
  const zoe = context('zoe', 'anonymous').firestore();
  await assertFails(getDoc(doc(zoe, 'invites/' + CODE)));
  await assertFails(getDoc(doc(zoe, 'circles/c1')));
  await assertSucceeds(redeem(zoe, 'zoe'));
  await assertSucceeds(getDoc(doc(zoe, 'circles/c1')));
  await assertFails(getDoc(doc(zoe, 'invites/' + CODE)));
  const sam = context('sam', 'anonymous').firestore();
  await assertFails(getDoc(doc(sam, 'circles/c1')));

  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'invites/' + CODE), { expiresAt: new Date(Date.now() - 1000) });
  });
  await assertFails(redeem(sam, 'sam'));

  await env.withSecurityRulesDisabled(async (ctx) => {
    await updateDoc(doc(ctx.firestore(), 'invites/' + CODE), { expiresAt: soon(), uses: 11 });
  });
  await assertFails(redeem(sam, 'sam'));

  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await updateDoc(doc(db, 'invites/' + CODE), { uses: 0 });
    await setDoc(doc(db, 'inviteHolds/sam'), { count: 5, window: new Date() });
  });
  await assertFails(redeem(sam, 'sam', { hold: { count: 6 }, holdMerge: true }));
});

test('a short code cannot be created, and deletion removes both cheers', async () => {
  const sam = context('sam', 'anonymous').firestore();
  const batch = writeBatch(sam);
  batch.set(doc(sam, 'circles/short'), { ownerUid: 'sam', name: 'A circle', inviteCode: 'ABCDEFGH', memberCount: 1 });
  batch.set(doc(sam, 'invites/ABCDEFGH'), { circleId: 'short', ownerUid: 'sam', expiresAt: soon(), uses: 0 });
  batch.set(doc(sam, 'circles/short/members/sam'), { uid: 'sam', name: 'A member' });
  batch.set(doc(sam, 'circles/short/pulses/sam'), { share: 'off', status: 'quiet' });
  batch.set(doc(sam, 'memberships/sam'), { circleId: 'short' });
  await assertFails(batch.commit());

  const alice = await openCircle('alice');
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'circles/c1/members/erin'), { uid: 'erin', name: 'Erin' });
    await updateDoc(doc(db, 'circles/c1'), { memberCount: 2 });
    await setDoc(doc(db, 'circles/c1/cheers/out'), { fromUid: 'alice', toUid: 'erin', kind: 'cheer' });
    await setDoc(doc(db, 'circles/c1/cheers/in'), { fromUid: 'erin', toUid: 'alice', kind: 'cheer' });
  });
  const stranger = context('sam', 'anonymous').firestore();
  await assertFails(deleteDoc(doc(stranger, 'circles/c1/cheers/in')));
  await assertFails(deleteDoc(doc(stranger, 'memberships/alice')));
  const drop = writeBatch(alice);
  drop.update(doc(alice, 'circles/c1'), { memberCount: 1 });
  drop.delete(doc(alice, 'circles/c1/members/alice'));
  drop.delete(doc(alice, 'circles/c1/pulses/alice'));
  drop.delete(doc(alice, 'circles/c1/cheers/out'));
  drop.delete(doc(alice, 'circles/c1/cheers/in'));
  drop.delete(doc(alice, 'memberships/alice'));
  drop.delete(doc(alice, 'invites/' + CODE));
  await assertSucceeds(drop.commit());
  await assertFails(getDoc(doc(alice, 'circles/c1/cheers/out')));
  await assertFails(getDoc(doc(alice, 'circles/c1/cheers/in')));
  await assertFails(getDoc(doc(alice, 'circles/c1/members/alice')));
});

test('a cheer is visible only to the people in it, and a rate cannot be reset while you stay', async () => {
  const alice = await openCircle('alice');
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'circles/c1/members/erin'), { uid: 'erin', name: 'Erin' });
    await setDoc(doc(db, 'circles/c1/members/sam'), { uid: 'sam', name: 'Sam' });
    await updateDoc(doc(db, 'circles/c1'), { memberCount: 3 });
  });
  await assertSucceeds(cheerBatch(alice, 'hello'));
  await assertSucceeds(getDoc(doc(alice, 'circles/c1/cheers/hello')));
  const erin = context('erin', 'anonymous').firestore();
  await assertSucceeds(getDoc(doc(erin, 'circles/c1/cheers/hello')));
  const sam = context('sam', 'anonymous').firestore();
  await assertFails(getDoc(doc(sam, 'circles/c1/cheers/hello')));
  await assertFails(deleteDoc(doc(alice, 'circles/c1/rates/alice')));
  await assertFails(deleteDoc(doc(alice, 'inviteHolds/alice')));
  const leave = writeBatch(alice);
  leave.update(doc(alice, 'circles/c1'), { memberCount: 2 });
  leave.delete(doc(alice, 'circles/c1/members/alice'));
  leave.delete(doc(alice, 'circles/c1/rates/alice'));
  await assertSucceeds(leave.commit());
});

test('a fast needs a real window and leaving decrements the count', async () => {
  const alice = context('alice', 'password').firestore();
  await assertFails(setDoc(doc(alice, 'users/alice/fasts/bad'), {
    startMs: 1_700_000_000_000,
    endMs: 1_600_000_000_000,
    targetHours: 16,
    protocolId: '16:8',
  }));
  await assertFails(setDoc(doc(alice, 'users/alice/fasts/long'), {
    startMs: 1_700_000_000_000,
    endMs: 1_700_000_000_000 + 3600000,
    targetHours: 200,
    protocolId: '16:8',
  }));
  await assertSucceeds(setDoc(doc(alice, 'users/alice/fasts/ok'), {
    startMs: 1_700_000_000_000,
    endMs: 1_700_000_000_000 + 16 * 3600000,
    targetHours: 16,
    protocolId: '16:8',
  }));
  const circle = await openCircle('alice');
  await assertFails(deleteDoc(doc(circle, 'circles/c1/members/alice')));
});

test('a user cannot read another uid companion data', async () => {
  const alice = context('alice', 'password').firestore();
  const profile = { gentle: false, faith: false, veg: true, pregnant: false, age: 30, protocolId: '16:8' };
  await assertSucceeds(setDoc(doc(alice, 'users/alice/profile/self'), profile));
  await assertSucceeds(setDoc(doc(alice, 'users/alice/meals/m1'), { name: 'idli', timestamp: 1 }));
  await assertSucceeds(setDoc(doc(alice, 'users/alice/plan/current'), { protocolId: '16:8' }));
  const bob = context('bob', 'password').firestore();
  await assertFails(getDoc(doc(bob, 'users/alice')));
  await assertFails(getDoc(doc(bob, 'users/alice/profile/self')));
  await assertFails(getDoc(doc(bob, 'users/alice/meals/m1')));
  await assertFails(getDoc(doc(bob, 'users/alice/companion/t1')));
  await assertFails(getDoc(doc(bob, 'users/alice/quota/companion')));
  await assertFails(setDoc(doc(bob, 'users/alice/meals/m2'), { name: 'dosa', timestamp: 2 }));
  await assertFails(setDoc(doc(alice, 'users/alice/profile/self'), { ...profile, name: 'Ada', email: 'a@b.c' }));
  await assertFails(setDoc(doc(alice, 'users/alice/quota/companion'), { day: '2026-12-16', count: 0, units: 0 }));
  await assertSucceeds(getDoc(doc(alice, 'users/alice/meals/m1')));
  await assertFails(setDoc(doc(alice, 'users/alice/companion/t1'), { role: 'companion', text: 'Connect to the internet to ask your companion.' }));
  assert.equal(rules.includes('Works offline'), false);
});

test('an anonymous user can write only their own log', async () => {
  const anon = context('anon1', 'anonymous').firestore();
  await assertSucceeds(setDoc(doc(anon, 'users/anon1/meals/m1'), { name: 'poha', timestamp: 1 }));
  await assertFails(getDoc(doc(anon, 'users/alice/meals/m1')));
  await assertFails(getDoc(doc(anon, 'users/anon1/backup/meta')));
});
