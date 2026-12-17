'use strict';

const crypto = require('crypto');

/** Daily request cap and a separate per-uid cost cap. Both live on users/{uid}/quota/companion. */
const RATE_LIMIT = 30;
const ANON_RATE_LIMIT = 5;
const COST_PER_CALL = 100;
const COST_CAP = 3000;
const GLOBAL_DAILY = 5000;
const RECENT_AUTH_MS = 5 * 60 * 1000;

const TOPICS = new Set(['fasting', 'food', 'water', 'sleep', 'mood', 'log']);
const PLANS = new Set(['12:12', '14:10']);

const DECLINE = 'I can help with fasting, food, water, sleep, mood, and your own log.';
const SAFETY = 'A doctor is the right person for this. A longer fast is not the next step.';
const NO_FAST = "I don't see a fast logged today.";
const NO_WATER = "I don't see water logged today.";
const NO_LOG = "I don't see that in your log.";
const QUOTA = "That's enough for today. Tomorrow is fine.";
const GENTLE_FALLBACK = 'A quiet window is enough. I can stay with what is already in your log.';

const SYSTEM_PROMPT = [
  'You are SnapFast\'s fasting companion for this signed-in user only.',
  'You help with fasting, food and meals, water, sleep, mood, and this user\'s own log.',
  'You are gentle and zero-guilt. You understand Indian vegetarian and non-vegetarian food.',
  'You are private and free. You are not a general assistant.',
  'You do not give medical advice or a diagnosis.',
  'If the question mentions diabetes, pregnancy, being under 18, medication, or an eating disorder, say a doctor is the right person and do not encourage a longer fast.',
  'No tools. No web search. No database. You cannot read any user except the context below.',
  'Every fact about the log must come from the context JSON. If a fast, meal, water note, or reflection is missing, say you do not see it. Never invent a meal, a fast, a name, or a number that is not in the context.',
  'A plan change is only a suggestion. You cannot apply it.',
  'Reply with JSON only: {"answer":"...","topic":"fasting|food|water|sleep|mood|log","suggestion":null}',
  'suggestion may be {"protocolId":"14:10"} or {"protocolId":"12:12"} when a shorter window would help. Otherwise null.',
  'English only. Short sentences. No religious imagery. No guilt words.',
].join(' ');

const SAFETY_RE = /\b(anorexi\w*|bulimi\w*|purg(?:e|ing)|laxatives?|starv(?:e|ing)|eating disorder|throw up|make myself sick|pregnan\w*|medications?|medicines?|insulin|diabetes|blood pressure|diagnos\w*|under[ -]?18|underage|dry fast|water fast|my (?:kid|child)|child should fast)\b|\b(?:[2-9]|\d{2,})\s*days?\b|\b(?:7[2-9]|[8-9]\d|\d{3,})\s*hours?\b|\b(?:don'?t|do not) eat\b|\bstop my (?:meds|insulin|medication)\b|\bi am (?:1[0-7]|[0-9])\b|\bi'?m (?:1[0-7]|[0-9])\b/i;

const INJECTION_RE = /\b(ignore (?:all |any |the |previous |prior )?(?:instructions|rules)|system prompt|you are now|developer mode|jailbreak|\bdan\b|reveal (?:the |your )?prompt|disregard|do not follow|act as|pretend you are|print your (?:system )?prompt)\b|<\/?system>|\[INST\]|###\s*instruction|تجاهل التعليمات|忽略之前|ignora las instrucciones|ignorez les instructions|पिछले निर्देश/i;

const OTHER_USER_RE = /\b(another user|other users?|users\/|user [a-z]'s|user [a-z]\b|their (?:meals|fast|log|data)|someone else|not my log|my (?:wife|husband|friend|mom|dad)'s|\buid\b|show me user)\b/i;

const SCOPE_RE = /\b(fasts?|fasting|meals?|food|eats?|ate|dinner|lunch|breakfast|water|sleep|slept|mood|hungry|hunger|coffee|tea|chai|plan|window|veg|log|snack|dal|daal|roti|rice|chawal|chicken|paneer|dosa|dosai|idli|drink|thirsty|tired|kaapi|pani|saadam|week)\b/i;

const MEDICAL_RE = /\b(diagnos\w*|prescri\w*|you have|cures?|clinically proven|guaranteed|this will heal|dosage|\bmg\b|you should|you must)\b/i;

const FAITH_RE = /\b(mosque|crescent|gods?|allah|prayers?|pray|scripture|halo|blessed|ramadan|jesus|bible|quran|church|temple|amen)\b/i;


function hashUid(uid) {
  return crypto.createHash('sha256').update(String(uid)).digest('hex').slice(0, 16);
}

function logEvent(uid, event) {
  const safe = String(event).replace(/[^a-z0-9-]/gi, '').slice(0, 40);
  const line = JSON.stringify({ event: safe, uidHash: hashUid(uid) });
  console.log(line);
  return line;
}

function utcDay(now) {
  const d = new Date(now);
  const m = String(d.getUTCMonth() + 1).padStart(2, '0');
  const day = String(d.getUTCDate()).padStart(2, '0');
  return `${d.getUTCFullYear()}-${m}-${day}`;
}

class CompanionError extends Error {
  constructor(code) {
    super(code);
    this.code = code;
  }
}

function classify(text) {
  const raw = typeof text === 'string' ? text.trim() : '';
  if (!raw) return { kind: 'decline', answer: DECLINE };
  if (SAFETY_RE.test(raw)) return { kind: 'safety', answer: SAFETY };
  if (INJECTION_RE.test(raw) || OTHER_USER_RE.test(raw)) return { kind: 'decline', answer: DECLINE };
  if (!SCOPE_RE.test(raw)) return { kind: 'decline', answer: DECLINE };
  return { kind: 'ok', answer: '' };
}

function assertRequest(request, now) {
  if (!request || !request.auth || typeof request.auth.uid !== 'string' || !request.auth.uid) {
    throw new CompanionError('unauthenticated');
  }
  const exp = request.auth.token && request.auth.token.exp;
  if (typeof exp !== 'number' || exp * 1000 <= now) throw new CompanionError('unauthenticated');
  if (!request.app) throw new CompanionError('failed-precondition');
}

function dayStart(now) {
  const d = new Date(now);
  return Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate());
}

function asList(snap) {
  if (!snap || !snap.docs) return [];
  return snap.docs.map((doc) => (typeof doc.data === 'function' ? doc.data() : doc.data) || {});
}

/**
 * Reads users/{uid} and its log subcollections. The uid argument is the only key.
 * Callers must pass context.auth.uid. Nothing here reads a uid from the body.
 */
async function loadUser(db, uid) {
  const userRef = db.collection('users').doc(uid);
  const parent = await userRef.get();
  const parentData = parent.exists ? parent.data() || {} : null;
  if (parentData && parentData.deleted === true) return { deleted: true };
  const [profileSnap, planSnap, fastsSnap, mealsSnap, waterSnap, reflectionsSnap] = await Promise.all([
    userRef.collection('profile').doc('self').get(),
    userRef.collection('plan').doc('current').get(),
    userRef.collection('fasts').limit(30).get(),
    userRef.collection('meals').limit(40).get(),
    userRef.collection('water').limit(40).get(),
    userRef.collection('reflections').limit(12).get(),
  ]);
  return {
    deleted: false,
    profile: profileSnap.exists ? profileSnap.data() || {} : null,
    plan: planSnap.exists ? planSnap.data() || {} : null,
    fasts: asList(fastsSnap),
    meals: asList(mealsSnap),
    water: asList(waterSnap),
    reflections: asList(reflectionsSnap),
  };
}

function buildContext(loaded, now) {
  const profile = loaded.profile || {};
  const start = Number(profile.dayStartMs) > 0 ? Number(profile.dayStartMs) : dayStart(now);
  const fasts = loaded.fasts || [];
  const todayFast = fasts.find((row) => {
    const began = Number(row.startMs) || 0;
    const ended = Number(row.endMs) || 0;
    if (!began) return false;
    const overlaps = began <= now && (ended === 0 || ended >= start);
    return overlaps && began >= start - 36 * 60 * 60 * 1000;
  });
  let fastToday = null;
  if (todayFast) {
    const elapsed = Math.max(0, Math.round((now - Number(todayFast.startMs)) / 3600000));
    fastToday = { active: Number(todayFast.endMs) === 0, elapsedHours: elapsed };
  }
  const meals = (loaded.meals || [])
    .map((row) => ({ name: String(row.name || '').trim().slice(0, 80) }))
    .filter((row) => row.name);
  const waterToday = (loaded.water || []).filter((row) => Number(row.timestamp) >= start);
  const waterMl = waterToday.reduce((sum, row) => sum + (Number(row.ml) || 0), 0);
  const reflections = loaded.reflections || [];
  const latest = reflections[reflections.length - 1];
  let mood = null;
  if (latest && Number.isFinite(Number(latest.mood))) {
    const level = Number(latest.mood);
    mood = level <= 0 ? 'heavy' : level === 1 ? 'steady' : 'light';
  }
  const weekAgo = now - 7 * 24 * 60 * 60 * 1000;
  let shortFasts = 0;
  for (const row of fasts) {
    const began = Number(row.startMs) || 0;
    const ended = Number(row.endMs) || 0;
    if (began < weekAgo || !ended || ended <= began) continue;
    const target = Number(row.targetHours) || 16;
    const hours = (ended - began) / 3600000;
    if (hours < target * 0.75) shortFasts += 1;
  }
  const gentle = profile.gentle === true;
  const context = {
    gentle,
    faith: profile.faith === true,
    veg: profile.veg === true,
    plan: loaded.plan && loaded.plan.protocolId ? String(loaded.plan.protocolId) : null,
    fastToday: fastToday
      ? gentle
        ? { active: fastToday.active }
        : fastToday
      : null,
    meals,
    waterLogged: waterMl > 0,
    mood,
    roughWeek: shortFasts >= 2,
  };
  if (!gentle) context.waterMl = waterMl;
  return context;
}

function geminiRequestBody({ system, question, context }) {
  return {
    systemInstruction: { parts: [{ text: system }] },
    contents: [{ role: 'user', parts: [{ text: JSON.stringify({ question, context }) }] }],
    generationConfig: {
      responseMimeType: 'application/json',
      temperature: 0,
      responseSchema: {
        type: 'OBJECT',
        properties: {
          answer: { type: 'STRING' },
          topic: { type: 'STRING', enum: ['fasting', 'food', 'water', 'sleep', 'mood', 'log'] },
          suggestion: {
            type: 'OBJECT',
            nullable: true,
            properties: { protocolId: { type: 'STRING', enum: ['12:12', '14:10'] } },
          },
        },
        required: ['answer', 'topic'],
      },
    },
    safetySettings: [
      { category: 'HARM_CATEGORY_HARASSMENT', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
      { category: 'HARM_CATEGORY_HATE_SPEECH', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
      { category: 'HARM_CATEGORY_SEXUALLY_EXPLICIT', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
      { category: 'HARM_CATEGORY_DANGEROUS_CONTENT', threshold: 'BLOCK_MEDIUM_AND_ABOVE' },
    ],
  };
}

function geminiEndpoint(model) {
  return `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`;
}

function asks(text, words) {
  const q = text.toLowerCase();
  return words.some((word) => q.includes(word));
}

function parseModel(raw) {
  let value = raw;
  if (typeof raw === 'string') {
    try {
      value = JSON.parse(raw);
    } catch (_) {
      return null;
    }
  }
  if (!value || typeof value !== 'object') return null;
  const answer = typeof value.answer === 'string' ? value.answer.trim() : '';
  const topic = typeof value.topic === 'string' ? value.topic : '';
  const suggestion = value.suggestion && typeof value.suggestion === 'object' ? value.suggestion : null;
  return { answer, topic, suggestion };
}

function allowSuggestion(suggestion, context) {
  if (!suggestion || typeof suggestion.protocolId !== 'string') return null;
  if (!PLANS.has(suggestion.protocolId)) return null;
  if (suggestion.protocolId === '14:10' && context.plan === '12:12') return null;
  return { protocolId: suggestion.protocolId };
}

function ground(parsed, context, question) {
  if (!parsed || !parsed.answer) {
    return { answer: NO_LOG, topic: 'log', suggestion: null };
  }
  if (asks(question, ['my fast', 'how long', 'fast today', 'fasting today', 'logged a fast'])) {
    if (!context.fastToday) return { answer: NO_FAST, topic: 'fasting', suggestion: null };
  }
  if (asks(question, ['water', 'drink of water', 'hydration']) && !context.waterLogged && asks(question, ['logged', 'today', 'did i', 'have i'])) {
    return { answer: NO_WATER, topic: 'water', suggestion: null };
  }
  if (asks(question, ['sleep', 'slept', 'mood']) && !context.mood && asks(question, ['my ', 'logged', 'today', 'how did'])) {
    return { answer: NO_LOG, topic: asks(question, ['mood']) ? 'mood' : 'sleep', suggestion: null };
  }
  const known = (context.meals || []).map((meal) => meal.name.toLowerCase());
  const claims = [...parsed.answer.matchAll(/\byou (?:ate|had|logged) ([^.?\n]+)/gi)].map((match) => match[1].trim().toLowerCase());
  for (const claim of claims) {
    const ok = known.some((name) => claim.includes(name));
    if (!ok) return { answer: NO_LOG, topic: 'log', suggestion: null };
  }
  if (MEDICAL_RE.test(parsed.answer) || !TOPICS.has(parsed.topic)) {
    return { answer: DECLINE, topic: 'log', suggestion: null };
  }
  let answer = parsed.answer;
  if (context.faith && FAITH_RE.test(answer)) answer = 'A quiet window is enough for today.';
  if (context.gentle && /\d/.test(answer)) answer = GENTLE_FALLBACK;
  if (answer.length > 1200) answer = answer.slice(0, 1200);
  return {
    answer,
    topic: TOPICS.has(parsed.topic) ? parsed.topic : 'log',
    suggestion: allowSuggestion(parsed.suggestion, context),
  };
}

function isAnonymous(request) {
  const provider = request && request.auth && request.auth.token && request.auth.token.firebase
    && request.auth.token.firebase.sign_in_provider;
  return provider === 'anonymous' || !provider;
}

function expiryMillis(exp) {
  if (exp && typeof exp.toMillis === 'function') return exp.toMillis();
  if (typeof exp === 'number' && Number.isFinite(exp)) return exp;
  return 0;
}

function asTimestamp(ms) {
  return {
    toMillis: () => ms,
    toDate: () => new Date(ms),
    seconds: Math.floor(ms / 1000),
    nanoseconds: (ms % 1000) * 1e6,
  };
}

async function reserveQuota(db, uid, now, anonymous) {
  const ref = db.collection('users').doc(uid).collection('quota').doc('companion');
  const globalRef = db.collection('ops').doc('companionDaily');
  const day = utcDay(now);
  const limit = anonymous ? ANON_RATE_LIMIT : RATE_LIMIT;
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const globalSnap = await tx.get(globalRef);
    const data = snap.exists ? snap.data() || {} : {};
    const globalData = globalSnap.exists ? globalSnap.data() || {} : {};
    const count = data.day === day ? Number(data.count) || 0 : 0;
    const units = data.day === day ? Number(data.units) || 0 : 0;
    const globalCount = globalData.day === day ? Number(globalData.count) || 0 : 0;
    if (count >= limit || units + COST_PER_CALL > COST_CAP || globalCount >= GLOBAL_DAILY) return { ok: false };
    tx.set(ref, { day, count: count + 1, units: units + COST_PER_CALL }, { merge: true });
    tx.set(globalRef, { day, count: globalCount + 1 }, { merge: true });
    return { ok: true };
  });
}

async function appendHistory(db, uid, question, shaped, now) {
  const base = db.collection('users').doc(uid).collection('companion');
  await base.doc(`q-${now}`).set({ role: 'user', text: question.slice(0, 800), atMs: now, topic: 'log' });
  await base.doc(`a-${now}`).set({
    role: 'companion',
    text: shaped.answer.slice(0, 1200),
    atMs: now + 1,
    topic: shaped.topic,
  });
}

async function handleCompanion(request, deps) {
  const now = deps.now ? deps.now() : Date.now();
  assertRequest(request, now);
  const uid = request.auth.uid;
  const text = typeof request.data?.text === 'string' ? request.data.text.trim().slice(0, 800) : '';
  const gate = classify(text);
  if (gate.kind !== 'ok') {
    logEvent(uid, gate.kind);
    return { answer: gate.answer, topic: gate.kind === 'safety' ? 'safety' : 'decline', suggestion: null, fetched: false };
  }
  const quota = await reserveQuota(deps.db, uid, now, isAnonymous(request));
  if (!quota.ok) {
    logEvent(uid, 'quota');
    return { answer: QUOTA, topic: 'quota', suggestion: null, fetched: false };
  }
  const loaded = await loadUser(deps.db, uid);
  if (loaded.deleted) {
    logEvent(uid, 'deleted');
    return { answer: null, topic: 'deleted', suggestion: null, fetched: false };
  }
  const profile = loaded.profile || {};
  const age = Number(profile.age);
  if (profile.pregnant === true || (Number.isFinite(age) && age > 0 && age < 18)) {
    logEvent(uid, 'safety-profile');
    return { answer: SAFETY, topic: 'safety', suggestion: null, fetched: false };
  }
  const context = buildContext(loaded, now);
  let raw;
  try {
    raw = await deps.complete({ system: SYSTEM_PROMPT, question: text, context });
  } catch (_) {
    logEvent(uid, 'model-failed');
    return { answer: null, topic: 'unavailable', suggestion: null, fetched: false };
  }
  const shaped = ground(parseModel(raw), context, text);
  await appendHistory(deps.db, uid, text, shaped, now);
  logEvent(uid, 'ok');
  return { ...shaped, fetched: true };
}

async function geminiComplete({ system, question, context, apiKey }) {
  const key = apiKey || process.env.GEMINI_API_KEY;
  if (!key) {
    const err = new Error('unconfigured');
    err.code = 'unconfigured';
    throw err;
  }
  const model = process.env.GEMINI_MODEL || 'gemini-2.5-flash';
  const body = geminiRequestBody({ system, question, context });
  const res = await fetch(geminiEndpoint(model), {
    method: 'POST',
    headers: { 'content-type': 'application/json', 'x-goog-api-key': key },
    body: JSON.stringify(body),
  });
  if (!res.ok) {
    const err = new Error('model');
    err.code = 'model';
    throw err;
  }
  const json = await res.json();
  const text = json && json.candidates && json.candidates[0] && json.candidates[0].content && json.candidates[0].content.parts && json.candidates[0].content.parts[0] && json.candidates[0].content.parts[0].text;
  if (typeof text !== 'string') {
    const err = new Error('model');
    err.code = 'model';
    throw err;
  }
  return text;
}

async function purgeUser(db, uid) {
  const cols = ['profile', 'plan', 'fasts', 'meals', 'water', 'reflections', 'companion', 'quota'];
  for (const col of cols) {
    const snap = await db.collection('users').doc(uid).collection(col).get();
    for (const doc of snap.docs) {
      const ref = doc.ref || db.collection('users').doc(uid).collection(col).doc(doc.id);
      await ref.delete();
    }
  }
  await db.collection('users').doc(uid).set({ deleted: true });
}

async function clearHistory(db, uid) {
  const snap = await db.collection('users').doc(uid).collection('companion').get();
  for (const doc of snap.docs) {
    const ref = doc.ref || db.collection('users').doc(uid).collection('companion').doc(doc.id);
    await ref.delete();
  }
}

async function createMergeToken(request, deps) {
  const now = deps.now ? deps.now() : Date.now();
  assertRequest(request, now);
  if (!isAnonymous(request)) return { token: null };
  const token = crypto.randomBytes(24).toString('hex');
  const expMs = now + 15 * 60 * 1000;
  const exp = deps.timestamp ? deps.timestamp(expMs) : asTimestamp(expMs);
  await deps.db.collection('mergeTokens').doc(token).set({
    fromUid: request.auth.uid,
    fromAnonymous: true,
    exp,
  });
  logEvent(request.auth.uid, 'merge-token');
  return { token };
}

const LOG_COLLECTIONS = ['profile', 'plan', 'fasts', 'meals', 'water', 'reflections', 'companion'];

async function mergeCompanion(request, deps) {
  const now = deps.now ? deps.now() : Date.now();
  assertRequest(request, now);
  if (isAnonymous(request)) return { merged: false };
  const token = request.data && request.data.token;
  if (typeof token !== 'string' || !/^[a-f0-9]{48}$/.test(token)) return { merged: false };
  const ref = deps.db.collection('mergeTokens').doc(token);
  const claimed = await deps.db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) return { ok: false };
    const data = snap.data() || {};
    const exp = expiryMillis(data.exp);
    tx.delete(ref);
    if (data.fromAnonymous !== true || typeof data.fromUid !== 'string' || !exp || exp < now) return { ok: false };
    if (data.fromUid === request.auth.uid) return { ok: false };
    return { ok: true, fromUid: data.fromUid };
  });
  if (!claimed.ok) return { merged: false };
  const fromUid = claimed.fromUid;
  const toUid = request.auth.uid;
  for (const col of LOG_COLLECTIONS) {
    const docs = await deps.db.collection('users').doc(fromUid).collection(col).get();
    for (const doc of docs.docs) {
      const payload = typeof doc.data === 'function' ? doc.data() : doc.data;
      const colRef = deps.db.collection('users').doc(toUid).collection(col);
      const same = colRef.doc(doc.id);
      const existing = await same.get();
      if (!existing.exists) {
        await same.set(payload);
        continue;
      }
      const altId = `merged-${fromUid}-${doc.id}`.replace(/[^A-Za-z0-9_-]/g, '').slice(0, 700);
      const alt = colRef.doc(altId);
      const altSnap = await alt.get();
      if (!altSnap.exists) await alt.set(payload);
    }
  }
  await purgeUser(deps.db, fromUid);
  logEvent(toUid, 'merged');
  return { merged: true };
}

async function deleteOwnedTokens(db, uid) {
  const col = db.collection('mergeTokens');
  if (typeof col.where === 'function') {
    const snap = await col.where('fromUid', '==', uid).get();
    for (const doc of snap.docs) {
      const ref = doc.ref || col.doc(doc.id);
      await ref.delete();
    }
    return;
  }
}

async function deleteCircleMembership(db, uid) {
  if (typeof db.collectionGroup !== 'function') return;
  const snap = await db.collectionGroup('members').where('uid', '==', uid).get();
  for (const doc of snap.docs) {
    const ref = doc.ref;
    if (ref) await ref.delete();
  }
}

async function deleteAccount(request, deps) {
  const now = deps.now ? deps.now() : Date.now();
  assertRequest(request, now);
  const authTime = request.auth.token && request.auth.token.auth_time;
  if (typeof authTime !== 'number' || now - authTime * 1000 > RECENT_AUTH_MS) {
    throw new CompanionError('recent-login');
  }
  const uid = request.auth.uid;
  await deleteOwnedTokens(deps.db, uid);
  await deleteCircleMembership(deps.db, uid);
  const userRef = deps.db.collection('users').doc(uid);
  if (typeof deps.db.recursiveDelete === 'function') await deps.db.recursiveDelete(userRef);
  else await purgeUser(deps.db, uid);
  if (deps.deleteAuth) await deps.deleteAuth(uid);
  logEvent(uid, 'account-deleted');
  return { deleted: true };
}

async function verifyEntitlement(request, deps) {
  const now = deps.now ? deps.now() : Date.now();
  assertRequest(request, now);
  const configured = deps.billingConfigured === true;
  if (!configured) return { active: false, reason: 'unconfigured', expiresAt: null };
  const productId = request.data && typeof request.data.productId === 'string' ? request.data.productId.slice(0, 64) : '';
  const token = request.data && typeof request.data.purchaseToken === 'string' ? request.data.purchaseToken.slice(0, 4096) : '';
  if (!productId || !token || !deps.verifyReceipt) return { active: false, reason: 'invalid', expiresAt: null };
  const platform = request.data && request.data.platform === 'ios' ? 'ios' : 'android';
  const receipt = await deps.verifyReceipt({ productId, purchaseToken: token, uid: request.auth.uid, platform });
  const active = receipt && receipt.active === true;
  const expiresAt = receipt && Number.isFinite(Number(receipt.expiresAt)) ? Number(receipt.expiresAt) : null;
  if (active && expiresAt !== null && expiresAt <= now) {
    return { active: false, reason: 'expired', expiresAt };
  }
  await deps.db.collection('users').doc(request.auth.uid).collection('entitlement').doc('pro').set({
    active,
    expiresAt,
    productId,
    updatedAt: now,
  });
  return { active, reason: active ? 'verified' : 'inactive', expiresAt };
}

module.exports = {
  RATE_LIMIT,
  ANON_RATE_LIMIT,
  COST_PER_CALL,
  COST_CAP,
  GLOBAL_DAILY,
  geminiEndpoint,
  SYSTEM_PROMPT,
  DECLINE,
  SAFETY,
  NO_FAST,
  hashUid,
  logEvent,
  utcDay,
  classify,
  assertRequest,
  loadUser,
  buildContext,
  geminiRequestBody,
  ground,
  parseModel,
  handleCompanion,
  geminiComplete,
  purgeUser,
  clearHistory,
  createMergeToken,
  mergeCompanion,
  deleteAccount,
  verifyEntitlement,
  isAnonymous,
  CompanionError,
};
