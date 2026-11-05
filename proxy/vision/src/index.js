/**
 * SnapFast vision proxy stub.
 * Verifies an App Check-ready request, calls xAI with XAI_API_KEY from the environment,
 * and returns the meal schema. Meal bytes are not logged or stored here.
 *
 * Not deployed by this repo. See README.md for wrangler dev / deploy.
 */

import { INSTRUCTION, MEAL_SCHEMA, extractModelText, normalizeMeal, userText } from "./meal.js";

const MAX_BODY = 6_000_000;

export default {
  async fetch(request, env) {
    const started = Date.now();
    const url = new URL(request.url);
    if (request.method === "GET" && (url.pathname === "/" || url.pathname === "/health")) {
      return json({ ok: true, provider: "grok" });
    }
    if (request.method !== "POST") return json({ error: "bad_request" }, 405);

    const allowed = await authorized(request, env);
    if (!allowed) return json({ error: "unauthorized" }, 401);

    const len = Number(request.headers.get("content-length") || "0");
    if (len > MAX_BODY) return json({ error: "too_large" }, 413);
    const buf = await request.arrayBuffer();
    if (buf.byteLength > MAX_BODY) return json({ error: "too_large" }, 413);

    let body;
    try {
      body = JSON.parse(new TextDecoder().decode(buf));
    } catch {
      return json({ error: "bad_request" }, 400);
    }
    const provider = body.provider === "gemini" ? "gemini" : "grok";
    const image = typeof body.image_base64 === "string" ? body.image_base64 : "";
    if (!image) return json({ error: "bad_request" }, 400);

    const uid = request.headers.get("X-SnapFast-Uid") || "";
    if (await quotaExceeded(env, uid)) return json({ error: "quota" }, 429);

    try {
      const meal = provider === "gemini" ? await callGemini(env, body, image) : await callGrok(env, body, image, uid);
      await noteScan(env, uid);
      console.log(JSON.stringify({
        message: "vision_done",
        provider,
        is_food: meal.is_food,
        latency_ms: Date.now() - started,
      }));
      return json(meal);
    } catch (err) {
      const status = err && err.status === 503 ? 503 : 502;
      console.error(JSON.stringify({
        message: "vision_failed",
        provider,
        status,
        latency_ms: Date.now() - started,
      }));
      return json({ error: status === 503 ? "unavailable" : "failed" }, status);
    }
  },
};

async function authorized(request, env) {
  const mode = env.APP_CHECK_MODE || "off";
  if (mode !== "enforce") return true;
  const token = request.headers.get("X-Firebase-AppCheck") || "";
  if (token.length > 20) return true;
  const dev = env.PROXY_DEV_KEY || "";
  const provided = request.headers.get("X-SnapFast-Key") || "";
  if (!dev || !provided) return false;
  return timingSafeEqual(provided, dev);
}

async function timingSafeEqual(provided, expected) {
  const encoder = new TextEncoder();
  const [a, b] = await Promise.all([
    crypto.subtle.digest("SHA-256", encoder.encode(provided)),
    crypto.subtle.digest("SHA-256", encoder.encode(expected)),
  ]);
  return crypto.subtle.timingSafeEqual(a, b);
}

function quotaKey(env, uid) {
  const cap = Number(env.DAILY_QUOTA || "0");
  if (!env.QUOTA_KV || !uid || !(cap > 0)) return null;
  return { cap };
}

async function quotaExceeded(env, uid) {
  const q = quotaKey(env, uid);
  if (!q) return false;
  const n = Number(await env.QUOTA_KV.get(await dailyKey(uid)) || "0");
  return n >= q.cap;
}

async function noteScan(env, uid) {
  if (!quotaKey(env, uid)) return;
  const key = await dailyKey(uid);
  const n = Number(await env.QUOTA_KV.get(key) || "0");
  await env.QUOTA_KV.put(key, String(n + 1), { expirationTtl: 172800 });
}

async function dailyKey(uid) {
  const day = new Date().toISOString().slice(0, 10);
  return `q:${await sha256(uid)}:${day}`;
}

async function sha256(text) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

async function callGrok(env, body, image, uid) {
  if (!env.XAI_API_KEY) {
    const err = new Error("no xai key");
    err.status = 503;
    throw err;
  }
  const mime = body.mime_type === "image/png" ? "image/png" : "image/jpeg";
  const payload = {
    model: env.GROK_MODEL || "grok-4.3",
    store: false,
    temperature: 0.2,
    input: [
      { role: "system", content: INSTRUCTION },
      {
        role: "user",
        content: [
          { type: "input_image", image_url: `data:${mime};base64,${image}` },
          { type: "input_text", text: userText(body.hint || "", body.cuisine || "") },
        ],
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
  const res = await fetch(`${base}/responses`, { method: "POST", headers, body: JSON.stringify(payload) });
  if (!res.ok) {
    console.error(JSON.stringify({ message: "xai_status", status: res.status }));
    throw new Error("xai");
  }
  const data = await res.json();
  return normalizeMeal(extractModelText(data));
}

async function callGemini(env, body, image) {
  if (!env.GEMINI_API_KEY) {
    const err = new Error("no gemini key");
    err.status = 503;
    throw err;
  }
  const model = env.GEMINI_MODEL || "gemini-3.1-flash-lite";
  const payload = {
    contents: [{
      parts: [
        { text: `${INSTRUCTION}\n${userText(body.hint || "", body.cuisine || "")}` },
        { inline_data: { mime_type: body.mime_type === "image/png" ? "image/png" : "image/jpeg", data: image } },
      ],
    }],
    generationConfig: { responseMimeType: "application/json", temperature: 0.2 },
  };
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`;
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json", "x-goog-api-key": env.GEMINI_API_KEY },
    body: JSON.stringify(payload),
  });
  if (!res.ok) {
    console.error(JSON.stringify({ message: "gemini_status", status: res.status }));
    throw new Error("gemini");
  }
  const data = await res.json();
  const text = data?.candidates?.[0]?.content?.parts?.[0]?.text || "";
  return normalizeMeal(text);
}

function json(obj, status = 200) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}
