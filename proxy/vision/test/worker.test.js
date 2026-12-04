import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { handleRequest as handle } from "../src/handler.js";
import { healthBody, logLine, redact, validateEnv } from "../src/guard.js";

const root = join(dirname(fileURLToPath(import.meta.url)), "../../..");
const blanket = JSON.parse(readFileSync(join(root, "app/src/test/resources/vision/blanket-reject.json"), "utf8"));
const SECRET = "xai-test-secret-value";

function memoryKv() {
  const m = new Map();
  return {
    async get(k) { return m.has(k) ? m.get(k) : null; },
    async put(k, v) { m.set(k, String(v)); },
  };
}

function env(over = {}) {
  return {
    VISION_ENV: "development",
    VISION_ENABLED: "true",
    GROK_MODEL: "grok-4.3",
    GEMINI_MODEL: "gemini-3.1-flash-lite",
    APP_CHECK_MODE: "off",
    XAI_ZDR: "false",
    XAI_API_KEY: SECRET,
    DAILY_QUOTA: "30",
    RATE_PER_MINUTE: "6",
    ALLOWED_ORIGINS: "",
    QUOTA_KV: memoryKv(),
    ...over,
  };
}

function prod(over = {}) {
  return env({ VISION_ENV: "production", APP_CHECK_MODE: "staged", ...over });
}

const APP_CHECK = { "X-Firebase-AppCheck": "a".repeat(24), "X-SnapFast-Uid": "user-12345678" };

function post(body, headers = {}, url = "https://vision.snapfast.test/") {
  return new Request(url, {
    method: "POST",
    headers: { "content-type": "application/json", ...headers },
    body: JSON.stringify(body),
  });
}

const mealBody = {
  provider: "grok",
  image_base64: "abcdEFGH0123+/==",
  mime_type: "image/jpeg",
  hint: "dinner",
  cuisine: "gulf",
};

function xai(meal, sink) {
  return async (url, init) => {
    if (sink) sink.push({ url, headers: init.headers, body: init.body });
    return new Response(JSON.stringify({ output_text: JSON.stringify(meal) }), {
      status: 200,
      headers: { "content-type": "application/json" },
    });
  };
}

const rice = {
  is_food: true,
  needs_user_review: false,
  confidence: 0.9,
  reject_reason: "",
  cuisine_hint: "gulf",
  items: [{ name: "Rice", grams: 180, calories: 230, protein_g: 4, carbs_g: 50, fat_g: 0.5 }],
};

test("production env requires a key, a pinned model, staged app check, and quota", () => {
  const bad = validateEnv({ VISION_ENV: "production", APP_CHECK_MODE: "off", XAI_ZDR: "false" });
  assert.equal(bad.ok, false);
  for (const name of ["XAI_API_KEY", "GROK_MODEL", "APP_CHECK_MODE", "QUOTA_KV", "DAILY_QUOTA"]) {
    assert.equal(bad.missing.includes(name), true);
  }
  assert.equal(validateEnv(prod()).ok, true);
  assert.equal(validateEnv(prod({ ALLOWED_ORIGINS: "*" })).ok, false);
  assert.equal(validateEnv(prod({ QUOTA_KV: undefined, QUOTA_DISABLED: "true" })).ok, true);
});

test("health reports readiness and never the key", async () => {
  const res = await handle(new Request("https://vision.snapfast.test/health"), prod());
  const body = await res.json();
  assert.equal(res.status, 200);
  assert.equal(body.ready, true);
  assert.equal(body.provider, "grok");
  assert.equal(body.model, "grok-4.3");
  assert.equal(body.app_check, "staged");
  assert.equal(body.app_check_verified, false);
  assert.equal(body.app_check_note, "not_required");
  assert.equal(body.quota, "kv");
  assert.equal(JSON.stringify(body).includes(SECRET), false);
  assert.equal(res.headers.get("access-control-allow-origin"), null);

  const down = await handle(new Request("https://vision.snapfast.test/health?ready=1"), prod({ XAI_API_KEY: "" }), { log() {} });
  assert.equal(down.status, 503);
  assert.equal((await down.json()).ready, false);
});

test("cors allows only listed origins and never a star", async () => {
  const locked = prod({ ALLOWED_ORIGINS: "https://snapfast.app" });
  const denied = await handle(new Request("https://vision.snapfast.test/", {
    method: "OPTIONS",
    headers: { Origin: "https://evil.example" },
  }), locked);
  assert.equal(denied.status, 403);
  assert.equal(denied.headers.get("access-control-allow-origin"), null);

  const allowed = await handle(new Request("https://vision.snapfast.test/health", {
    headers: { Origin: "https://snapfast.app" },
  }), locked);
  assert.equal(allowed.headers.get("access-control-allow-origin"), "https://snapfast.app");
  assert.equal(allowed.headers.get("access-control-allow-origin") === "*", false);

  const star = await handle(new Request("https://vision.snapfast.test/health", {
    headers: { Origin: "https://evil.example" },
  }), env({ ALLOWED_ORIGINS: "*" }));
  assert.equal(star.headers.get("access-control-allow-origin"), null);
});

test("staged app check does not block, enforce only checks the header, and a missing key does not call xAI", async () => {
  let calls = 0;
  const fetchImpl = xai(rice, null);
  const counting = async (url, init) => { calls++; return fetchImpl(url, init); };
  const staged = await handle(post(mealBody), prod(), { fetch: counting });
  assert.equal(staged.status, 200);
  assert.equal(calls, 1);

  calls = 0;
  const missingHeader = await handle(post(mealBody), prod({ APP_CHECK_MODE: "enforce" }), { fetch: counting });
  assert.equal(missingHeader.status, 401);
  assert.equal((await missingHeader.json()).error, "unauthorized");
  assert.equal(calls, 0);
  assert.equal((await handle(new Request("https://vision.snapfast.test/health"), prod({ APP_CHECK_MODE: "enforce" }))).status, 200);
  const enforced = await (await handle(new Request("https://vision.snapfast.test/health"), prod({ APP_CHECK_MODE: "enforce" }))).json();
  assert.equal(enforced.app_check_note, "header_only");
  assert.equal(enforced.app_check_verified, false);

  const missingKey = await handle(post(mealBody, APP_CHECK), prod({ XAI_API_KEY: "" }), { fetch: counting, log() {} });
  const missingBody = await missingKey.json();
  assert.equal(missingKey.status, 503);
  assert.equal(missingBody.error, "unavailable");
  assert.equal(calls, 0);
  assert.equal(JSON.stringify(missingBody).includes(SECRET), false);
});

test("blanket and mixed meal never come back with macros", async () => {
  const logs = [];
  const blanketRes = await handle(post(mealBody, APP_CHECK), prod(), {
    fetch: xai(blanket),
    log: (line) => logs.push(line),
  });
  const rejected = await blanketRes.json();
  assert.equal(rejected.is_food, false);
  assert.deepEqual(rejected.items, []);
  assert.equal(JSON.stringify(rejected).includes("Mixed meal"), false);
  assert.equal(logs.join("").includes(SECRET), false);
  assert.equal(logs.join("").includes("abcdEFGH"), false);

  const mixed = await handle(post(mealBody, APP_CHECK), prod(), {
    fetch: xai({
      is_food: true,
      confidence: 0.99,
      items: [{ name: "Mixed meal", grams: 350, calories: 500, protein_g: 25, carbs_g: 55, fat_g: 18 }],
    }),
  });
  const dropped = await mixed.json();
  assert.equal(dropped.is_food, false);
  assert.deepEqual(dropped.items, []);
});

test("grok call is stateless and the zero-retention header is opt-in", async () => {
  const sent = [];
  const res = await handle(post(mealBody, APP_CHECK), prod({ XAI_ZDR: "true" }), { fetch: xai(rice, sent) });
  assert.equal(res.status, 200);
  assert.equal((await res.json()).items[0].name, "Rice");
  const payload = JSON.parse(sent[0].body);
  assert.equal(payload.store, false);
  assert.equal(payload.model, "grok-4.3");
  assert.equal(Object.hasOwn(payload, "previous_response_id"), false);
  assert.equal(sent[0].headers["x-zero-data-retention"], "true");
  assert.equal(sent[0].headers.Authorization, `Bearer ${SECRET}`);
  assert.equal(payload.safety_identifier === "user-12345678", false);
  assert.match(payload.safety_identifier, /^[a-f0-9]{64}$/);

  const plain = [];
  await handle(post(mealBody, APP_CHECK), prod({ XAI_ZDR: "false" }), { fetch: xai(rice, plain) });
  assert.equal(plain[0].headers["x-zero-data-retention"], undefined);
});

test("quota and per-minute rate limit return structured errors", async () => {
  const quotaEnv = prod({ DAILY_QUOTA: "1", RATE_PER_MINUTE: "10" });
  const first = await handle(post(mealBody, APP_CHECK), quotaEnv, { fetch: xai(rice) });
  assert.equal(first.status, 200);
  const second = await handle(post(mealBody, APP_CHECK), quotaEnv, { fetch: xai(rice) });
  assert.equal(second.status, 429);
  const quota = await second.json();
  assert.equal(quota.error, "quota");
  assert.equal(typeof quota.message, "string");

  const rateEnv = prod({ DAILY_QUOTA: "30", RATE_PER_MINUTE: "1" });
  assert.equal((await handle(post(mealBody, APP_CHECK), rateEnv, { fetch: xai(rice) })).status, 200);
  const blocked = await handle(post(mealBody, APP_CHECK), rateEnv, { fetch: xai(rice) });
  assert.equal(blocked.status, 429);
  assert.equal((await blocked.json()).error, "rate_limited");
});

test("a non-food result does not spend the daily scan", async () => {
  const quotaEnv = prod({ DAILY_QUOTA: "1", RATE_PER_MINUTE: "10" });
  const rejected = await handle(post(mealBody, APP_CHECK), quotaEnv, { fetch: xai(blanket) });
  assert.equal(rejected.status, 200);
  assert.equal((await rejected.json()).is_food, false);
  const food = await handle(post(mealBody, APP_CHECK), quotaEnv, { fetch: xai(rice) });
  assert.equal(food.status, 200);
  assert.equal((await food.json()).is_food, true);
  const third = await handle(post(mealBody, APP_CHECK), quotaEnv, { fetch: xai(rice) });
  assert.equal(third.status, 429);
  assert.equal((await third.json()).error, "quota");
});

test("a provider failure does not spend the daily scan", async () => {
  const quotaEnv = prod({ DAILY_QUOTA: "1", RATE_PER_MINUTE: "10" });
  const down = await handle(post(mealBody, APP_CHECK), quotaEnv, {
    fetch: async () => new Response("no", { status: 500 }),
  });
  assert.equal(down.status, 502);
  const food = await handle(post(mealBody, APP_CHECK), quotaEnv, { fetch: xai(rice) });
  assert.equal(food.status, 200);
});

test("the entry module exports only the default fetch handler", async () => {
  const mod = await import("../src/index.js");
  assert.deepEqual(Object.keys(mod).sort(), ["default"]);
  assert.equal(typeof mod.default.fetch, "function");
});

test("unknown provider, kill switch, and thrown secrets stay out of the response and the log", async () => {
  let calls = 0;
  const logs = [];
  const bad = await handle(post({ ...mealBody, provider: "local" }, APP_CHECK), prod(), {
    fetch: async () => { calls++; return new Response("no"); },
  });
  assert.equal(bad.status, 400);
  assert.equal((await bad.json()).error, "bad_provider");
  assert.equal(calls, 0);

  const killed = await handle(post(mealBody, APP_CHECK), prod({ VISION_ENABLED: "false" }), {
    fetch: async () => { calls++; return new Response("no"); },
  });
  assert.equal(killed.status, 503);
  assert.equal(calls, 0);

  const leaked = await handle(post(mealBody, APP_CHECK), prod(), {
    fetch: async () => { throw new Error(`upstream ${SECRET} Bearer ${SECRET}`); },
    log: (line) => logs.push(line),
  });
  const text = await leaked.text();
  assert.equal(leaked.status, 502);
  assert.equal(text.includes(SECRET), false);
  assert.equal(logs.join("").includes(SECRET), false);
  assert.equal(logs.join("").includes("Bearer"), false);
});

test("redact and health helpers hide secret material", () => {
  assert.equal(redact(`Authorization: Bearer ${SECRET}`).includes(SECRET), false);
  assert.equal(logLine({ message: "x", authorization: SECRET, image_base64: "abcd", hint: "name" }).includes(SECRET), false);
  assert.equal(logLine({ message: "x", authorization: SECRET, image_base64: "abcd" }).includes("abcd"), false);
  const health = healthBody(prod());
  assert.equal(JSON.stringify(health).includes(SECRET), false);
  assert.equal(health.app_check_verified, false);
  assert.equal(health.app_check_verify, false);
});

test("app check jwt verification stays off unless the env flag is on", async () => {
  let checks = 0;
  const verifyAppCheck = async () => {
    checks += 1;
    return false;
  };
  const flagged = prod({ APP_CHECK_MODE: "enforce", APP_CHECK_VERIFY: "true" });
  const denied = await handle(post(mealBody, APP_CHECK), flagged, { verifyAppCheck, fetch: xai(rice) });
  assert.equal(denied.status, 401);
  assert.equal(checks, 1);
  const health = healthBody(flagged);
  assert.equal(health.app_check_verify, true);
  assert.equal(health.app_check_note, "jwt");
  const open = await handle(post(mealBody, APP_CHECK), prod({ APP_CHECK_MODE: "enforce" }), {
    verifyAppCheck,
    fetch: xai(rice),
  });
  assert.equal(open.status, 200);
  assert.equal(checks, 1);
});
