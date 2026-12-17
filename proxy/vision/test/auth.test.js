import test from "node:test";
import assert from "node:assert/strict";
import { createSign, generateKeyPairSync } from "node:crypto";
import { handleRequest as handle } from "../src/handler.js";
import { clearJwksCache, APP_CHECK_JWKS, AUTH_JWKS } from "../src/jwt.js";
import { MemoryQuotaNamespace, VisionQuota, mutate } from "../src/quota.js";
import { quotaIdentity } from "../src/guard.js";

const PROJECT_ID = "snapfast-test";
const PROJECT_NUMBER = "123456789012";
const NOW = Date.UTC(2026, 11, 17, 12, 0, 0);

function pair(kid) {
  const { publicKey, privateKey } = generateKeyPairSync("rsa", { modulusLength: 2048 });
  const jwk = publicKey.export({ format: "jwk" });
  jwk.kid = kid;
  jwk.alg = "RS256";
  jwk.use = "sig";
  return { privateKey, jwk };
}

const appKey = pair("app-key-1");
const authKey = pair("auth-key-1");
const otherKey = pair("other-key");

function b64url(value) {
  const buf = Buffer.isBuffer(value) ? value : Buffer.from(value);
  return buf.toString("base64url");
}

function sign(privateKey, payload, header = {}) {
  const h = b64url(JSON.stringify({ alg: "RS256", typ: "JWT", ...header }));
  const p = b64url(JSON.stringify(payload));
  const data = `${h}.${p}`;
  const sig = createSign("RSA-SHA256").update(data).sign(privateKey);
  return `${data}.${b64url(sig)}`;
}

function appToken(over = {}, key = appKey, header = {}) {
  return sign(key.privateKey, {
    iss: `https://firebaseappcheck.googleapis.com/${PROJECT_NUMBER}`,
    aud: [`projects/${PROJECT_NUMBER}`, `projects/${PROJECT_ID}`],
    sub: `1:${PROJECT_NUMBER}:android:abc`,
    exp: Math.floor(NOW / 1000) + 3600,
    iat: Math.floor(NOW / 1000),
    ...over,
  }, { kid: key.jwk.kid, ...header });
}

function idToken(over = {}, key = authKey, header = {}) {
  const uid = over.sub || "user-verified1";
  return sign(key.privateKey, {
    iss: `https://securetoken.google.com/${PROJECT_ID}`,
    aud: PROJECT_ID,
    sub: uid,
    user_id: uid,
    exp: Math.floor(NOW / 1000) + 3600,
    iat: Math.floor(NOW / 1000),
    auth_time: Math.floor(NOW / 1000),
    ...over,
  }, { kid: key.jwk.kid, ...header });
}

function env(over = {}) {
  return {
    VISION_ENV: "production",
    VISION_ENABLED: "true",
    GROK_MODEL: "grok-4.3",
    APP_CHECK_MODE: "enforce",
    APP_CHECK_VERIFY: "true",
    FIREBASE_PROJECT_ID: PROJECT_ID,
    FIREBASE_PROJECT_NUMBER: PROJECT_NUMBER,
    XAI_ZDR: "false",
    XAI_API_KEY: "xai-test-secret-value",
    DAILY_QUOTA: "30",
    GLOBAL_DAILY: "2000",
    RATE_PER_MINUTE: "6",
    ALLOWED_ORIGINS: "",
    QUOTA: new MemoryQuotaNamespace(),
    ...over,
  };
}

function routed(extra) {
  return async (url, init) => {
    if (url === APP_CHECK_JWKS) return Response.json({ keys: [appKey.jwk] });
    if (url === AUTH_JWKS) return Response.json({ keys: [authKey.jwk] });
    if (extra) return extra(url, init);
    return new Response("unexpected", { status: 500 });
  };
}

const meal = {
  provider: "grok",
  image_base64: "abcdEFGH0123+/==",
  mime_type: "image/jpeg",
};

const rice = {
  is_food: true,
  confidence: 0.9,
  items: [{ name: "Rice", grams: 180, calories: 230, protein_g: 4, carbs_g: 50, fat_g: 0.5 }],
};

function xai() {
  return async () => new Response(JSON.stringify({ output_text: JSON.stringify(rice) }), {
    status: 200,
    headers: { "content-type": "application/json" },
  });
}

function post(headers = {}) {
  return new Request("https://vision.snapfast.test/", {
    method: "POST",
    headers: { "content-type": "application/json", ...headers },
    body: JSON.stringify(meal),
  });
}

function authed(uid = "user-verified1", headerUid = "spoofed-user") {
  return {
    "X-Firebase-AppCheck": appToken(),
    Authorization: `Bearer ${idToken({ sub: uid, user_id: uid })}`,
    "X-SnapFast-Uid": headerUid,
  };
}

test.beforeEach(() => clearJwksCache());

test("quota identity ignores anything that was not verified", () => {
  assert.equal(quotaIdentity("user-verified1", "1.2.3.4"), "u:user-verified1");
  assert.equal(quotaIdentity("", "1.2.3.4"), "ip:1.2.3.4");
  assert.equal(quotaIdentity("short", "9.9.9.9"), "u:short");
  assert.equal(quotaIdentity("", ""), null);
  assert.equal(quotaIdentity("user-verified1\nadmin", "1.2.3.4"), "ip:1.2.3.4");
});

test("missing, forged, expired, and wrong-project tokens do not call xAI", async () => {
  let calls = 0;
  const fetchImpl = routed(async () => { calls += 1; return xai()(); });
  const base = { fetch: fetchImpl, now: NOW };

  const missing = await handle(post(), env(), base);
  assert.equal(missing.status, 401);
  assert.equal(calls, 0);

  const appOnly = await handle(post({ "X-Firebase-AppCheck": appToken() }), env(), base);
  assert.equal(appOnly.status, 401);

  const unsigned = `${b64url(JSON.stringify({ alg: "none", typ: "JWT", kid: "app-key-1" }))}.${b64url("{}")}.`;
  const noneAlg = await handle(post({
    "X-Firebase-AppCheck": unsigned,
    Authorization: `Bearer ${idToken()}`,
  }), env(), base);
  assert.equal(noneAlg.status, 401);

  const forged = await handle(post({
    "X-Firebase-AppCheck": appToken(),
    Authorization: `Bearer ${idToken({}, otherKey)}`,
  }), env(), base);
  assert.equal(forged.status, 401);

  const expired = await handle(post({
    "X-Firebase-AppCheck": appToken({ exp: Math.floor(NOW / 1000) - 3600 }),
    Authorization: `Bearer ${idToken()}`,
  }), env(), base);
  assert.equal(expired.status, 401);

  const wrongAud = await handle(post({
    "X-Firebase-AppCheck": appToken(),
    Authorization: `Bearer ${idToken({ aud: "other-project" })}`,
  }), env(), base);
  assert.equal(wrongAud.status, 401);

  const wrongIss = await handle(post({
    "X-Firebase-AppCheck": appToken({ iss: "https://firebaseappcheck.googleapis.com/999" }),
    Authorization: `Bearer ${idToken()}`,
  }), env(), base);
  assert.equal(wrongIss.status, 401);
  assert.equal(calls, 0);
});

test("a verified pair is accepted and a spoofed uid header does not reset the limit", async () => {
  const shared = env({ RATE_PER_MINUTE: "1", DAILY_QUOTA: "30" });
  const fetchImpl = routed(xai());
  const first = await handle(post(authed("user-verified1", "user-aaaaaaaa")), shared, { fetch: fetchImpl, now: NOW });
  assert.equal(first.status, 200);
  const spoofed = await handle(post(authed("user-verified1", "user-bbbbbbbb")), shared, { fetch: fetchImpl, now: NOW });
  assert.equal(spoofed.status, 429);
  assert.equal((await spoofed.json()).error, "rate_limited");
  const other = await handle(post(authed("user-verified2", "user-verified1")), shared, { fetch: fetchImpl, now: NOW });
  assert.equal(other.status, 200);
});

test("the global daily cap is shared and counters are atomic", async () => {
  const shared = env({ GLOBAL_DAILY: "1", DAILY_QUOTA: "30", RATE_PER_MINUTE: "10" });
  const fetchImpl = routed(xai());
  assert.equal((await handle(post(authed("user-verified1")), shared, { fetch: fetchImpl, now: NOW })).status, 200);
  const blocked = await handle(post(authed("user-verified2")), shared, { fetch: fetchImpl, now: NOW });
  assert.equal(blocked.status, 429);
  assert.equal((await blocked.json()).error, "quota");

  const ns = new MemoryQuotaNamespace();
  const one = { action: "reserve", slots: [{ key: "slot", cap: 1 }] };
  const results = await Promise.all([
    ns.get().fetch(new Request("https://quota.internal/", { method: "POST", body: JSON.stringify(one) })),
    ns.get().fetch(new Request("https://quota.internal/", { method: "POST", body: JSON.stringify(one) })),
  ]);
  const bodies = await Promise.all(results.map((res) => res.json()));
  assert.equal(bodies.filter((body) => body.ok).length, 1);

  const storage = new Map();
  const state = {
    storage: {
      async get(k) { return storage.get(k); },
      async put(k, v) { storage.set(k, v); },
    },
    blockConcurrencyWhile(fn) { return fn(); },
  };
  const object = new VisionQuota(state);
  const reserved = await object.fetch(new Request("https://quota.internal/", {
    method: "POST",
    body: JSON.stringify({ action: "reserve", slots: [{ key: "g:q:2026-12-17", cap: 2 }] }),
  }));
  assert.equal((await reserved.json()).ok, true);
  const again = new VisionQuota(state);
  const second = await again.fetch(new Request("https://quota.internal/", {
    method: "POST",
    body: JSON.stringify({ action: "reserve", slots: [{ key: "g:q:2026-12-17", cap: 2 }] }),
  }));
  assert.equal((await second.json()).ok, true);
  const third = await again.fetch(new Request("https://quota.internal/", {
    method: "POST",
    body: JSON.stringify({ action: "reserve", slots: [{ key: "g:q:2026-12-17", cap: 2 }] }),
  }));
  assert.equal((await third.json()).ok, false);
});
