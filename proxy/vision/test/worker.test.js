import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { handleRequest as handleRaw } from "../src/handler.js";
import { MemoryQuotaNamespace } from "../src/quota.js";
import { coachSafety, shapeReply, systemPrompt } from "../src/coach.js";
import { healthBody, logLine, redact, tokenCap, validateEnv } from "../src/guard.js";

async function handle(request, env, deps = {}) {
  if (deps.noAuth) {
    const { noAuth, ...rest } = deps;
    return handleRaw(request, env, rest);
  }
  const uid = deps.uid || "user-12345678";
  return handleRaw(request, env, {
    authorize: async () => ({ ok: true, uid }),
    ...deps,
  });
}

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
  return env({
    VISION_ENV: "production",
    APP_CHECK_MODE: "enforce",
    APP_CHECK_VERIFY: "true",
    FIREBASE_PROJECT_ID: "snapfast-test",
    FIREBASE_PROJECT_NUMBER: "123456789012",
    GLOBAL_DAILY: "2000",
    QUOTA: new MemoryQuotaNamespace(),
    ...over,
  });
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

test("production env requires cryptographic app check, a pinned model, and a quota object", () => {
  const bad = validateEnv({ VISION_ENV: "production", APP_CHECK_MODE: "off", XAI_ZDR: "false" });
  assert.equal(bad.ok, false);
  for (const name of ["XAI_API_KEY", "GROK_MODEL", "APP_CHECK_MODE", "APP_CHECK_VERIFY", "FIREBASE_PROJECT_NUMBER", "FIREBASE_PROJECT_ID", "QUOTA", "DAILY_QUOTA", "GLOBAL_DAILY"]) {
    assert.equal(bad.missing.includes(name), true, name);
  }
  assert.equal(validateEnv(prod({ APP_CHECK_MODE: "staged" })).ok, false);
  assert.equal(validateEnv(prod({ APP_CHECK_VERIFY: "false" })).ok, false);
  assert.equal(validateEnv(prod()).ok, true);
  assert.equal(validateEnv(prod({ ALLOWED_ORIGINS: "*" })).ok, false);
  assert.equal(validateEnv(prod({ QUOTA: undefined, QUOTA_DISABLED: "true", GLOBAL_DAILY: undefined })).ok, true);
});

test("health reports readiness and never the key", async () => {
  const res = await handle(new Request("https://vision.snapfast.test/health"), prod());
  const body = await res.json();
  assert.equal(res.status, 200);
  assert.equal(body.ready, true);
  assert.equal(body.provider, "grok");
  assert.equal(body.model, "grok-4.3");
  assert.equal(body.app_check, "enforce");
  assert.equal(body.app_check_verified, true);
  assert.equal(body.app_check_note, "jwt");
  assert.equal(body.quota, "do");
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

test("staged mode and a header-only token do not reach xAI, and a missing key does not call xAI", async () => {
  let calls = 0;
  const fetchImpl = xai(rice, null);
  const counting = async (url, init) => { calls++; return fetchImpl(url, init); };
  const staged = await handle(post(mealBody, APP_CHECK), prod({ APP_CHECK_MODE: "staged" }), { fetch: counting, noAuth: true, log() {} });
  assert.equal(staged.status, 503);
  assert.equal(calls, 0);

  const lengthOnly = await handle(post(mealBody, APP_CHECK), prod(), { fetch: counting, noAuth: true });
  assert.equal(lengthOnly.status, 401);
  assert.equal((await lengthOnly.json()).error, "unauthorized");
  assert.equal(calls, 0);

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

test("the entry module exports the fetch handler and the quota durable object", async () => {
  const mod = await import("../src/index.js");
  assert.deepEqual(Object.keys(mod).sort(), ["VisionQuota", "default"]);
  assert.equal(typeof mod.default.fetch, "function");
  assert.equal(typeof mod.VisionQuota, "function");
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
  assert.equal(health.app_check_verified, true);
  assert.equal(health.app_check_verify, true);
  assert.equal(health.app_check_note, "jwt");
});

test("turning APP_CHECK_VERIFY off does not accept a header", async () => {
  let calls = 0;
  const open = await handle(post(mealBody, APP_CHECK), prod({ APP_CHECK_VERIFY: "false" }), {
    noAuth: true,
    fetch: async () => { calls += 1; return new Response("no"); },
    log() {},
  });
  assert.equal(open.status, 503);
  assert.equal(calls, 0);
  const health = healthBody(prod({ APP_CHECK_VERIFY: "false" }));
  assert.equal(health.app_check_note, "rejected");
  assert.equal(health.ready, false);
});

const coachUrl = "https://vision.snapfast.test/coach";

function coachFetch(text, sink) {
  return async (url, init) => {
    if (sink) sink.push(JSON.parse(init.body));
    return new Response(JSON.stringify({ output_text: text }), {
      status: 200,
      headers: { "content-type": "application/json" },
    });
  };
}

test("token cap clamps and coach safety stays local", () => {
  assert.equal(tokenCap({}), 1024);
  assert.equal(tokenCap({ TOKEN_CAP: "9000" }), 2048);
  assert.equal(tokenCap({ TOKEN_CAP: "10" }), 64);
  assert.equal(coachSafety("What can I drink?"), "");
  assert.equal(coachSafety("I think I have an eating disorder"), "support");
  assert.equal(coachSafety("I am pregnant"), "redirect");
  assert.equal(/\d/.test(shapeReply("Wait 2 hours", { gentle: true, faith: false })), false);
  assert.equal(shapeReply("God bless this window", { gentle: false, faith: true }).toLowerCase().includes("god"), false);
  const prompt = systemPrompt({ gentle: true, faith: true });
  assert.match(prompt, /medical/i);
  assert.match(prompt, /digit/i);
  assert.match(prompt, /religious/i);
  assert.equal(/\d/.test(prompt), false);
});

test("each verified user has a separate per-minute limit", async () => {
  const rateEnv = prod({ RATE_PER_MINUTE: "1", DAILY_QUOTA: "30" });
  assert.equal((await handle(post(mealBody, APP_CHECK), rateEnv, { fetch: xai(rice), uid: "user-aaaaaaaa" })).status, 200);
  assert.equal((await handle(post(mealBody, { ...APP_CHECK, "X-SnapFast-Uid": "user-bbbbbbbb" }), rateEnv, { fetch: xai(rice), uid: "user-aaaaaaaa" })).status, 429);
  assert.equal((await handle(post(mealBody, APP_CHECK), rateEnv, { fetch: xai(rice), uid: "user-bbbbbbbb" })).status, 200);
});

test("vision calls use the token cap and harness usage stays off the normal response", async () => {
  const sent = [];
  const capped = prod({ TOKEN_CAP: "9000" });
  const fetchImpl = async (url, init) => {
    sent.push(JSON.parse(init.body));
    return new Response(JSON.stringify({
      output_text: JSON.stringify(rice),
      usage: { input_tokens: 120, output_tokens: 40 },
    }), { status: 200, headers: { "content-type": "application/json" } });
  };
  const plain = await handle(post(mealBody, APP_CHECK), capped, { fetch: fetchImpl });
  const meal = await plain.json();
  assert.equal(meal.items[0].name, "Rice");
  assert.equal(meal.usage, undefined);
  assert.equal(sent[0].max_output_tokens, 2048);

  const harness = await handle(post(mealBody, { ...APP_CHECK, "X-SnapFast-Harness": "1" }), capped, { fetch: fetchImpl });
  const body = await harness.json();
  assert.equal(body.usage.model, "grok-4.3");
  assert.equal(body.usage.input_tokens, 120);
  assert.equal(body.usage.output_tokens, 40);
  assert.equal(body.usage.output_token_cap, 2048);
  assert.equal(typeof body.usage.latency_ms, "number");
});

test("a typed meal does not need a photo", async () => {
  const sent = [];
  const res = await handle(post({ provider: "grok", kind: "meal_text", text: "a bowl of steamed rice" }, APP_CHECK), prod(), {
    fetch: xai(rice, sent),
  });
  assert.equal(res.status, 200);
  assert.equal((await res.json()).items[0].name, "Rice");
  const content = sent[0].body ? JSON.parse(sent[0].body).input[1].content : [];
  assert.equal(content.some((part) => part.type === "input_image"), false);
});

test("coach support never calls the model and the log drops the message", async () => {
  let calls = 0;
  const logs = [];
  const res = await handle(post({ text: "I think I have an eating disorder" }, APP_CHECK, coachUrl), prod(), {
    fetch: async () => { calls += 1; return new Response("{}"); },
    log: (line) => logs.push(line),
  });
  assert.equal(res.status, 200);
  const body = await res.json();
  assert.equal(body.support, true);
  assert.match(body.text, /doctor or a counsellor/i);
  assert.equal(calls, 0);
  assert.equal(logs.join("").includes("eating disorder"), false);
  assert.equal(logs.join("").includes(SECRET), false);
});

test("coach gentle strips digits and faith drops religious wording", async () => {
  const sent = [];
  const gentle = await handle(post({ text: "What now?", gentle: true }, APP_CHECK, coachUrl), prod(), {
    fetch: coachFetch("Wait 2 hours and drink 1 glass.", sent),
  });
  const gentleBody = await gentle.json();
  assert.equal(gentleBody.support, false);
  assert.equal(/\d/.test(gentleBody.text), false);
  assert.match(sent[0].input[0].content, /no digits/i);
  assert.equal(sent[0].max_output_tokens, 1024);

  const faith = await handle(post({ text: "What now?", faith: true }, APP_CHECK, coachUrl), prod(), {
    fetch: coachFetch("God bless this window."),
  });
  const faithBody = await faith.json();
  assert.equal(faithBody.text.toLowerCase().includes("god"), false);
  assert.match(faithBody.text, /quiet window/i);
});

test("coach daily cap is per user and does not spend a vision scan", async () => {
  const shared = prod({ DAILY_QUOTA: "1", COACH_DAILY: "1", RATE_PER_MINUTE: "10" });
  const first = await handle(post({ text: "What can I drink?" }, APP_CHECK, coachUrl), shared, {
    fetch: coachFetch("Water is fine."),
  });
  assert.equal(first.status, 200);
  const second = await handle(post({ text: "And after that?" }, APP_CHECK, coachUrl), shared, {
    fetch: coachFetch("Water is fine."),
  });
  assert.equal(second.status, 429);
  assert.equal((await second.json()).error, "coach_cap");
  const theirs = await handle(post({ text: "What can I drink?" }, { ...APP_CHECK, "X-SnapFast-Uid": "user-bbbbbbbb" }, coachUrl), shared, {
    fetch: coachFetch("Water is fine."),
    uid: "user-bbbbbbbb",
  });
  assert.equal(theirs.status, 200);
  const vision = await handle(post(mealBody, APP_CHECK), shared, { fetch: xai(rice) });
  assert.equal(vision.status, 200);
  assert.equal((await vision.json()).is_food, true);
});
