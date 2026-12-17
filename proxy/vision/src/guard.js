/**
 * Pure checks for the vision Worker. No I/O, so node:test can run them
 * without a Workers runtime. Secrets are never copied into return values.
 */

import { projectNumberOk } from "./appcheck.js";
import { projectIdOk } from "./idtoken.js";

export const GROK_MODELS = new Set(["grok-4.3", "grok-4.7"]);

export const CUISINES = new Set([
  "gulf", "us", "uk", "de", "fr", "es", "br", "mx", "tr", "id", "in_n", "in_s", "jp",
]);

const ERRORS = {
  unauthorized: [401, "Request was not accepted."],
  quota: [429, "Daily scan limit reached."],
  rate_limited: [429, "Too many photos. Wait a moment."],
  unavailable: [503, "Meal analysis is unavailable."],
  failed: [502, "Meal analysis failed."],
  bad_request: [400, "Request could not be read."],
  bad_provider: [400, "Unknown analyzer."],
  too_large: [413, "Photo is too large."],
  cors: [403, "Request was not accepted."],
  coach_cap: [429, "That's enough for today."],
  coach_rate: [429, "Too many messages. Wait a moment."],
};

export function errorBody(code) {
  const [status, message] = ERRORS[code] || ERRORS.failed;
  return { status, body: { error: code in ERRORS ? code : "failed", message } };
}

export function validateEnv(env) {
  const missing = [];
  const production = env.VISION_ENV === "production";
  const mode = env.APP_CHECK_MODE || "off";
  if (!["off", "staged", "enforce"].includes(mode)) missing.push("APP_CHECK_MODE");
  if (env.GROK_MODEL && !GROK_MODELS.has(env.GROK_MODEL)) missing.push("GROK_MODEL");
  if (production) {
    if (!env.XAI_API_KEY) missing.push("XAI_API_KEY");
    if (!GROK_MODELS.has(env.GROK_MODEL || "")) missing.push("GROK_MODEL");
    if (mode !== "enforce") missing.push("APP_CHECK_MODE");
    if (env.APP_CHECK_VERIFY !== "true") missing.push("APP_CHECK_VERIFY");
    if (!projectNumberOk(env)) missing.push("FIREBASE_PROJECT_NUMBER");
    if (!projectIdOk(env)) missing.push("FIREBASE_PROJECT_ID");
    if (env.XAI_ZDR !== "true" && env.XAI_ZDR !== "false") missing.push("XAI_ZDR");
    if (env.XAI_BASE_URL && !String(env.XAI_BASE_URL).startsWith("https://api.x.ai")) missing.push("XAI_BASE_URL");
    const origins = String(env.ALLOWED_ORIGINS || "");
    if (origins.split(",").some((s) => s.trim() === "*")) missing.push("ALLOWED_ORIGINS");
    if (env.QUOTA_DISABLED !== "true") {
      if (!env.QUOTA) missing.push("QUOTA");
      if (!(Number(env.DAILY_QUOTA) > 0)) missing.push("DAILY_QUOTA");
      if (!(Number(env.GLOBAL_DAILY) > 0)) missing.push("GLOBAL_DAILY");
    }
  }
  return { ok: missing.length === 0, missing, production };
}

function appCheckNote(env, mode) {
  const verified = mode === "enforce"
    && env.APP_CHECK_VERIFY === "true"
    && projectNumberOk(env)
    && projectIdOk(env);
  if (verified) return "jwt";
  if (mode === "off" && env.VISION_ENV !== "production") return "off";
  return "rejected";
}

export function healthBody(env) {
  const v = validateEnv(env);
  const enabled = env.VISION_ENABLED !== "false";
  const mode = ["off", "staged", "enforce"].includes(env.APP_CHECK_MODE) ? env.APP_CHECK_MODE : "off";
  const note = appCheckNote(env, mode);
  return {
    ok: true,
    provider: "grok",
    model: GROK_MODELS.has(env.GROK_MODEL) ? env.GROK_MODEL : "grok-4.3",
    ready: v.ok && enabled && Boolean(env.XAI_API_KEY),
    enabled,
    app_check: mode || "off",
    app_check_verify: env.APP_CHECK_VERIFY === "true",
    app_check_verified: note === "jwt",
    // Production is jwt only. staged and header-length checks are rejected.
    app_check_note: note,
    quota: env.QUOTA_DISABLED === "true" ? "disabled" : env.QUOTA ? "do" : "off",
    zdr: env.XAI_ZDR === "true",
    token_cap: tokenCap(env),
    coach_daily: coachDailyCap(env),
    global_daily: globalDailyCap(env),
  };
}

export function allowedOrigins(env) {
  return String(env.ALLOWED_ORIGINS || "")
    .split(",")
    .map((s) => s.trim())
    .filter((s) => s && s !== "*");
}

/** No Origin (the Android client) means no CORS headers. `*` is never reflected. */
export function corsFor(request, env) {
  const origin = request.headers.get("Origin");
  if (!origin) return { absent: true, allowed: true, headers: {} };
  const list = allowedOrigins(env);
  if (!list.includes(origin)) return { absent: false, allowed: false, headers: {} };
  return {
    absent: false,
    allowed: true,
    headers: {
      "Access-Control-Allow-Origin": origin,
      "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type, X-Firebase-AppCheck, Authorization, X-SnapFast-Uid, X-SnapFast-Key",
      "Access-Control-Max-Age": "86400",
      Vary: "Origin",
    },
  };
}

export function rateLimitPerMinute(env) {
  const n = Number(env.RATE_PER_MINUTE);
  if (Number.isFinite(n) && n > 0) return Math.floor(n);
  if (env.VISION_ENV === "production" && env.RATE_DISABLED !== "true") return 6;
  return 0;
}

export function dailyCap(env) {
  if (env.QUOTA_DISABLED === "true") return 0;
  const n = Number(env.DAILY_QUOTA);
  return Number.isFinite(n) && n > 0 ? Math.floor(n) : 0;
}

/** Hard ceiling for one model call. A higher TOKEN_CAP is clamped, never trusted. */
export const TOKEN_CAP_CEILING = 2048;
export const TOKEN_CAP_FLOOR = 64;
export const TOKEN_CAP_DEFAULT = 1024;

export function tokenCap(env) {
  const n = Number(env?.TOKEN_CAP);
  const chosen = Number.isFinite(n) && n > 0 ? Math.floor(n) : TOKEN_CAP_DEFAULT;
  if (chosen > TOKEN_CAP_CEILING) return TOKEN_CAP_CEILING;
  if (chosen < TOKEN_CAP_FLOOR) return TOKEN_CAP_FLOOR;
  return chosen;
}

/** Coach replies per identity per day. Separate from the vision scan quota. */
export function coachDailyCap(env) {
  if (env?.COACH_DISABLED === "true") return 0;
  const n = Number(env?.COACH_DAILY);
  if (Number.isFinite(n) && n > 0) return Math.min(40, Math.floor(n));
  return 12;
}

/** Shared ceiling for billable vision and coach calls. Production requires this. */
export function globalDailyCap(env) {
  if (env?.GLOBAL_QUOTA_DISABLED === "true") return 0;
  const n = Number(env?.GLOBAL_DAILY);
  if (Number.isFinite(n) && n > 0) return Math.min(100000, Math.floor(n));
  return 0;
}

/**
 * Quota key. `verifiedSub` must be the uid from a verified Firebase ID token.
 * A client-supplied header is never accepted. Outside production, an address
 * set by the platform (CF-Connecting-IP) is the only fallback.
 */
export function quotaIdentity(verifiedSub, ip) {
  const u = String(verifiedSub || "").trim();
  if (u.length >= 1 && u.length <= 128 && /^[A-Za-z0-9_-]+$/.test(u)) return `u:${u}`;
  const addr = String(ip || "").trim();
  if (addr && /^[0-9a-fA-F:.]+$/.test(addr) && addr.length <= 64) return `ip:${addr}`;
  return null;
}

export function cleanImage(raw) {
  let s = String(raw || "").trim();
  const prefixed = s.match(/^data:image\/(?:jpeg|png);base64,([A-Za-z0-9+/=\s]+)$/i);
  if (prefixed) s = prefixed[1];
  s = s.replace(/\s/g, "");
  return s;
}

export function clampHint(hint) {
  return String(hint || "").replace(/\s+/g, " ").trim().slice(0, 200);
}

export function clampCuisine(cuisine) {
  const c = String(cuisine || "").trim();
  return CUISINES.has(c) ? c : "";
}

const SECRETISH = /(?:sk-|xai-|AIza)[A-Za-z0-9_-]{8,}|Bearer\s+\S{8,}/gi;

export function redact(value) {
  return String(value ?? "").replace(SECRETISH, "[redacted]");
}

const DROP_LOG_KEYS = new Set([
  "image", "image_base64", "body", "key", "authorization", "prompt", "hint",
  "text", "context", "reply", "messages", "message_text",
]);

/** Structured log line. Drops photo and secret fields, then redacts anything that still looks like a key. */
export function logLine(obj) {
  const safe = {};
  for (const [k, v] of Object.entries(obj || {})) {
    if (DROP_LOG_KEYS.has(k)) continue;
    if (typeof v === "string") safe[k] = redact(v).slice(0, 200);
    else if (typeof v === "number" || typeof v === "boolean" || v == null) safe[k] = v;
    else if (Array.isArray(v) && v.every((x) => typeof x === "string")) safe[k] = v.map((x) => redact(x).slice(0, 80));
  }
  return JSON.stringify(safe);
}
