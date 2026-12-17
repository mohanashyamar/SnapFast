/**
 * Request gate for the vision Worker.
 * Production accepts a request only after both the App Check JWT and the
 * Firebase Auth ID token verify. A client header is never the caller.
 */

import { verifyFirebaseAppCheck } from "./appcheck.js";
import { verifyFirebaseIdToken } from "./idtoken.js";

function bearer(request) {
  const header = request.headers.get("Authorization") || "";
  const match = /^Bearer ([A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+)$/.exec(header);
  return match ? match[1] : "";
}

async function timingSafeEqual(provided, expected) {
  const encoder = new TextEncoder();
  const [a, b] = await Promise.all([
    crypto.subtle.digest("SHA-256", encoder.encode(provided)),
    crypto.subtle.digest("SHA-256", encoder.encode(expected)),
  ]);
  return crypto.subtle.timingSafeEqual(a, b);
}

async function verifyBoth(request, env, deps) {
  const fetchImpl = deps.fetch || fetch;
  const verifyApp = deps.verifyAppCheck || verifyFirebaseAppCheck;
  const verifyId = deps.verifyIdToken || verifyFirebaseIdToken;
  const appToken = request.headers.get("X-Firebase-AppCheck") || "";
  const idToken = bearer(request);
  if (!appToken || !idToken) return { ok: false };
  try {
    const app = await verifyApp(appToken, env, fetchImpl, deps);
    if (!app || app.ok !== true) return { ok: false };
    const id = await verifyId(idToken, env, fetchImpl, deps);
    if (!id || id.ok !== true || typeof id.uid !== "string" || !id.uid) return { ok: false };
    return { ok: true, uid: id.uid, appId: app.sub || "" };
  } catch {
    return { ok: false };
  }
}

/**
 * Production never returns ok without cryptographic verification.
 * Development with APP_CHECK_MODE=off stays open for wrangler dev.
 * A dev key is accepted only outside production, and it does not carry a uid.
 */
export async function authorizeRequest(request, env, deps = {}) {
  const production = env.VISION_ENV === "production";
  const mode = env.APP_CHECK_MODE || "off";
  if (production) {
    if (mode !== "enforce" || env.APP_CHECK_VERIFY !== "true") return { ok: false };
    return verifyBoth(request, env, deps);
  }
  if (mode === "off") return { ok: true, uid: null };
  if (mode !== "enforce") return { ok: false };
  const appToken = request.headers.get("X-Firebase-AppCheck") || "";
  const idToken = bearer(request);
  if (!appToken && !idToken) {
    const dev = env.PROXY_DEV_KEY || "";
    const provided = request.headers.get("X-SnapFast-Key") || "";
    if (!dev || !provided) return { ok: false };
    if (await timingSafeEqual(provided, dev)) return { ok: true, uid: null, dev: true };
    return { ok: false };
  }
  return verifyBoth(request, env, deps);
}
