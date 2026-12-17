/**
 * SnapFast vision proxy.
 * Holds XAI_API_KEY, calls xAI with store:false, and returns the meal schema.
 * Meal bytes, dish names, and secrets are not logged or stored here.
 *
 * This Worker is not deployed by CI. There is no live URL until you follow README.md.
 */

import { INSTRUCTION, MEAL_SCHEMA, extractModelText, normalizeMeal, userText } from "./meal.js";
import { authorizeRequest } from "./auth.js";
import {
  clampCoachText,
  coachSafety,
  safeContext,
  shapeReply,
  supportText,
  systemPrompt,
} from "./coach.js";
import {
  GROK_MODELS,
  clampCuisine,
  clampHint,
  cleanImage,
  coachDailyCap,
  corsFor,
  dailyCap,
  errorBody,
  globalDailyCap,
  healthBody,
  logLine,
  quotaIdentity,
  rateLimitPerMinute,
  tokenCap,
  validateEnv,
} from "./guard.js";

const MAX_BODY = 6_000_000;
const MAX_IMAGE = 1_500_000;

export async function handleRequest(request, env, deps = {}) {
  const started = Date.now();
  const fetchImpl = deps.fetch || fetch;
  const log = (obj) => {
    const line = logLine(obj);
    if (deps.log) deps.log(line);
    else if (obj.level === "error") console.error(line);
    else console.log(line);
  };
  const cors = corsFor(request, env);
  if (!cors.allowed) return respond("cors", cors.headers);

  if (request.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: cors.headers });
  }

  const url = new URL(request.url);
  if (request.method === "GET" && (url.pathname === "/" || url.pathname === "/health")) {
    const body = healthBody(env);
    const status = url.searchParams.get("ready") === "1" && !body.ready ? 503 : 200;
    return json(body, status, cors.headers);
  }
  if (request.method !== "POST") return respond("bad_request", cors.headers, 405);

  const envCheck = validateEnv(env);
  if (!envCheck.ok) {
    log({ level: "error", message: "env_invalid", missing: envCheck.missing });
    return respond("unavailable", cors.headers);
  }
  if (env.VISION_ENABLED === "false") {
    log({ level: "error", message: "vision_disabled" });
    return respond("unavailable", cors.headers);
  }

  const auth = await (deps.authorize ? deps.authorize(request, env, deps) : authorizeRequest(request, env, deps));
  if (!auth || auth.ok !== true) return respond("unauthorized", cors.headers);
  const uid = typeof auth.uid === "string" ? auth.uid : "";

  const read = await readBody(request);
  if (read.error) return respond(read.error, cors.headers);

  let body;
  try {
    body = JSON.parse(new TextDecoder().decode(read.bytes));
  } catch {
    return respond("bad_request", cors.headers);
  }
  if (!body || typeof body !== "object" || Array.isArray(body)) return respond("bad_request", cors.headers);
  if (url.pathname === "/coach") {
    return handleCoach(request, env, body, cors, log, started, fetchImpl, uid);
  }
  if (body.provider !== "grok" && body.provider !== "gemini") return respond("bad_provider", cors.headers);

  const textOnly = body.kind === "meal_text";
  let image = "";
  let mime = "";
  let hint = clampHint(body.hint);
  if (textOnly) {
    hint = clampHint(body.text || body.hint);
    if (!hint) return respond("bad_request", cors.headers);
  } else {
    image = cleanImage(body.image_base64);
    if (!image || !/^[A-Za-z0-9+/=]+$/.test(image)) return respond("bad_request", cors.headers);
    if (image.length > MAX_IMAGE) return respond("too_large", cors.headers);
    mime = body.mime_type === "image/png" ? "image/png" : body.mime_type === "image/jpeg" ? "image/jpeg" : "";
    if (!mime) return respond("bad_request", cors.headers);
    if (body.kind === "nutrition_label" && !hint) hint = "Nutrition label";
  }

  const provider = body.provider;
  const cuisine = clampCuisine(body.cuisine);
  const identity = quotaIdentity(uid, request.headers.get("CF-Connecting-IP"))
    || (env.VISION_ENV === "production" ? null : "local");
  if (!identity) return respond("unauthorized", cors.headers);
  const minuteKey = await counterKey("rl", identity, minuteBucket());
  const dayKey = await counterKey("q", identity, dayBucket());
  const globalKey = `g:q:${dayBucket()}`;

  let held = [];
  try {
    const minute = await quotaOp(env, { action: "reserve", slots: [{ key: minuteKey, cap: rateLimitPerMinute(env) }] });
    if (!minute.ok) return respond("rate_limited", cors.headers);
    const daily = await quotaOp(env, {
      action: "reserve",
      slots: [
        { key: dayKey, cap: dailyCap(env) },
        { key: globalKey, cap: globalDailyCap(env) },
      ],
    });
    if (!daily.ok) return respond("quota", cors.headers);
    held = daily.keys || [];
  } catch {
    log({ level: "error", message: "quota_error" });
    return respond("unavailable", cors.headers);
  }

  try {
    const result = provider === "gemini"
      ? await callGemini(env, image, mime, hint, cuisine, fetchImpl)
      : await callGrok(env, image, mime, hint, cuisine, uid, fetchImpl);
    const meal = result.meal;
    if (!meal.is_food) {
      try {
        await quotaOp(env, { action: "release", keys: held });
      } catch {
        log({ level: "error", message: "quota_error" });
      }
    }
    const latency = Date.now() - started;
    log({
      message: "vision_done",
      provider,
      is_food: meal.is_food,
      status: 200,
      latency_ms: latency,
    });
    const harness = request.headers.get("X-SnapFast-Harness") === "1";
    const out = harness
      ? {
          ...meal,
          usage: {
            model: result.model,
            input_tokens: result.usage.input_tokens,
            output_tokens: result.usage.output_tokens,
            latency_ms: latency,
            output_token_cap: tokenCap(env),
          },
        }
      : meal;
    return json(out, 200, cors.headers);
  } catch (err) {
    try {
      await quotaOp(env, { action: "release", keys: held });
    } catch {
      log({ level: "error", message: "quota_error" });
    }
    const status = err && err.status === 503 ? 503 : 502;
    log({
      level: "error",
      message: "vision_failed",
      provider,
      status,
      latency_ms: Date.now() - started,
    });
    return respond(status === 503 ? "unavailable" : "failed", cors.headers);
  }
}

function respond(code, extra, statusOverride) {
  const { status, body } = errorBody(code);
  return json(body, statusOverride || status, extra);
}

function json(obj, status, extra) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8", ...(extra || {}) },
  });
}

async function readBody(request) {
  const declared = request.headers.get("content-length");
  if (declared && Number(declared) > MAX_BODY) return { error: "too_large" };
  if (!request.body) return { error: "bad_request" };
  const reader = request.body.getReader();
  const chunks = [];
  let total = 0;
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    total += value.byteLength;
    if (total > MAX_BODY) {
      await reader.cancel();
      return { error: "too_large" };
    }
    chunks.push(value);
  }
  const bytes = new Uint8Array(total);
  let off = 0;
  for (const c of chunks) {
    bytes.set(c, off);
    off += c.byteLength;
  }
  return { bytes };
}

function minuteBucket() {
  return String(Math.floor(Date.now() / 60000));
}

function dayBucket() {
  return new Date().toISOString().slice(0, 10);
}

async function counterKey(kind, identity, bucket) {
  return `${kind}:${await sha256(identity)}:${bucket}`;
}

async function quotaOp(env, op) {
  const ns = env.QUOTA;
  if (!ns) {
    if (env.VISION_ENV === "production" && env.QUOTA_DISABLED !== "true") {
      const err = new Error("quota");
      err.status = 503;
      throw err;
    }
    return { ok: true, keys: [] };
  }
  const stub = ns.get(ns.idFromName("snapfast-vision"));
  const res = await stub.fetch("https://quota.internal/op", { method: "POST", body: JSON.stringify(op) });
  if (!res.ok) {
    const err = new Error("quota");
    err.status = 503;
    throw err;
  }
  return res.json();
}

async function sha256(text) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

async function callGrok(env, image, mime, hint, cuisine, uid, fetchImpl) {
  const model = env.GROK_MODEL || "grok-4.3";
  if (!env.XAI_API_KEY || !GROK_MODELS.has(model)) fail(503);
  const payload = {
    model,
    store: false,
    temperature: 0.2,
    max_output_tokens: tokenCap(env),
    input: [
      { role: "system", content: INSTRUCTION },
      {
        role: "user",
        content: image
          ? [
              { type: "input_image", image_url: `data:${mime};base64,${image}` },
              { type: "input_text", text: userText(hint, cuisine) },
            ]
          : [{ type: "input_text", text: userText(hint, cuisine) }],
      },
    ],
    text: { format: { type: "json_schema", name: "meal_estimate", strict: true, schema: MEAL_SCHEMA } },
  };
  if (uid) payload.safety_identifier = await sha256(uid);
  const base = (env.XAI_BASE_URL || "https://api.x.ai/v1").replace(/\/$/, "");
  const headers = {
    Authorization: `Bearer ${env.XAI_API_KEY}`,
    "Content-Type": "application/json",
  };
  if (env.XAI_ZDR === "true") headers["x-zero-data-retention"] = "true";
  const res = await fetchImpl(`${base}/responses`, { method: "POST", headers, body: JSON.stringify(payload) });
  if (!res.ok) {
    await res.body?.cancel?.();
    fail(res.status === 401 || res.status === 403 ? 503 : 502);
  }
  const data = await res.json();
  return { meal: normalizeMeal(extractModelText(data)), usage: readUsage(data), model };
}

async function callGemini(env, image, mime, hint, cuisine, fetchImpl) {
  if (!env.GEMINI_API_KEY) fail(503);
  const model = env.GEMINI_MODEL || "gemini-3.1-flash-lite";
  if (!/^[a-z0-9.-]{1,64}$/.test(model)) fail(503);
  const payload = {
    contents: [{
      parts: [
        { text: `${INSTRUCTION}\n${userText(hint, cuisine)}` },
        { inline_data: { mime_type: mime, data: image } },
      ],
    }],
    generationConfig: { responseMimeType: "application/json", temperature: 0.2, maxOutputTokens: tokenCap(env) },
  };
  if (!image) payload.contents[0].parts = [{ text: `${INSTRUCTION}\n${userText(hint, cuisine)}` }];
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`;
  const res = await fetchImpl(url, {
    method: "POST",
    headers: { "Content-Type": "application/json", "x-goog-api-key": env.GEMINI_API_KEY },
    body: JSON.stringify(payload),
  });
  if (!res.ok) {
    await res.body?.cancel?.();
    fail(502);
  }
  const data = await res.json();
  const text = data?.candidates?.[0]?.content?.parts?.[0]?.text || "";
  return { meal: normalizeMeal(text), usage: readUsage(data), model };
}

async function handleCoach(request, env, body, cors, log, started, fetchImpl, uid) {
  const text = clampCoachText(body.text);
  if (!text) return respond("bad_request", cors.headers);
  const gentle = body.gentle === true;
  const faith = body.faith === true;
  const context = safeContext(body.context, { gentle, faith });
  const identity = quotaIdentity(uid, request.headers.get("CF-Connecting-IP"))
    || (env.VISION_ENV === "production" ? null : "local");
  if (!identity) return respond("unauthorized", cors.headers);
  const minuteKey = await counterKey("rl", identity, minuteBucket());
  const dayKey = await counterKey("coach", identity, dayBucket());
  const globalKey = `g:q:${dayBucket()}`;

  try {
    const minute = await quotaOp(env, { action: "reserve", slots: [{ key: minuteKey, cap: rateLimitPerMinute(env) }] });
    if (!minute.ok) return respond("coach_rate", cors.headers);
  } catch {
    log({ level: "error", message: "quota_error" });
    return respond("unavailable", cors.headers);
  }

  const safety = coachSafety(text);
  if (safety) {
    log({ message: "coach_support", support: true, status: 200, latency_ms: Date.now() - started });
    return json({ support: true, text: supportText(safety) }, 200, cors.headers);
  }

  let held = [];
  try {
    const daily = await quotaOp(env, {
      action: "reserve",
      slots: [
        { key: dayKey, cap: coachDailyCap(env) },
        { key: globalKey, cap: globalDailyCap(env) },
      ],
    });
    if (!daily.ok) return respond("coach_cap", cors.headers);
    held = daily.keys || [];
  } catch {
    log({ level: "error", message: "quota_error" });
    return respond("unavailable", cors.headers);
  }

  try {
    const reply = await callCoach(env, text, context, gentle, faith, uid, fetchImpl);
    const shaped = shapeReply(reply, { gentle, faith });
    log({ message: "coach_done", support: false, status: 200, latency_ms: Date.now() - started });
    return json({ support: false, text: shaped }, 200, cors.headers);
  } catch (err) {
    try {
      await quotaOp(env, { action: "release", keys: held });
    } catch {
      log({ level: "error", message: "quota_error" });
    }
    const status = err && err.status === 503 ? 503 : 502;
    log({ level: "error", message: "coach_failed", status, latency_ms: Date.now() - started });
    return respond(status === 503 ? "unavailable" : "failed", cors.headers);
  }
}

async function callCoach(env, text, context, gentle, faith, uid, fetchImpl) {
  const model = env.GROK_MODEL || "grok-4.3";
  if (!env.XAI_API_KEY || !GROK_MODELS.has(model)) fail(503);
  const user = context ? `${text}\n\nContext: ${context}` : text;
  const payload = {
    model,
    store: false,
    temperature: 0.4,
    max_output_tokens: tokenCap(env),
    input: [
      { role: "system", content: systemPrompt({ gentle, faith }) },
      { role: "user", content: user },
    ],
  };
  if (uid) payload.safety_identifier = await sha256(uid);
  const base = (env.XAI_BASE_URL || "https://api.x.ai/v1").replace(/\/$/, "");
  const headers = {
    Authorization: `Bearer ${env.XAI_API_KEY}`,
    "Content-Type": "application/json",
  };
  if (env.XAI_ZDR === "true") headers["x-zero-data-retention"] = "true";
  const res = await fetchImpl(`${base}/responses`, { method: "POST", headers, body: JSON.stringify(payload) });
  if (!res.ok) {
    await res.body?.cancel?.();
    fail(res.status === 401 || res.status === 403 ? 503 : 502);
  }
  const data = await res.json();
  return extractModelText(data);
}

function readUsage(data) {
  const usage = data?.usage || data?.usageMetadata || {};
  return {
    input_tokens: finiteToken(usage.input_tokens ?? usage.prompt_tokens ?? usage.promptTokenCount),
    output_tokens: finiteToken(usage.output_tokens ?? usage.completion_tokens ?? usage.candidatesTokenCount),
  };
}

function finiteToken(value) {
  const n = Number(value);
  return Number.isFinite(n) && n >= 0 ? Math.floor(n) : null;
}

function fail(status) {
  const err = new Error("provider");
  err.status = status;
  throw err;
}
