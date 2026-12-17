/**
 * Firebase App Check JWT verification.
 * Production always runs this. A present header is not enough.
 */

import { APP_CHECK_JWKS, audienceIncludes, verifyRs256 } from "./jwt.js";

export function projectNumberOk(env) {
  return /^[0-9]{6,20}$/.test(String(env?.FIREBASE_PROJECT_NUMBER || ""));
}

export async function verifyFirebaseAppCheck(token, env, fetchImpl = fetch, deps = {}) {
  const project = String(env?.FIREBASE_PROJECT_NUMBER || "");
  if (!projectNumberOk(env)) return { ok: false };
  const payload = await verifyRs256(token, {
    jwksUrl: APP_CHECK_JWKS,
    fetchImpl,
    now: deps.now || Date.now(),
    check(claims) {
      const iss = `https://firebaseappcheck.googleapis.com/${project}`;
      if (claims.iss !== iss) return false;
      if (!audienceIncludes(claims, `projects/${project}`)) return false;
      if (typeof claims.sub !== "string" || !claims.sub || claims.sub.length > 256) return false;
      return true;
    },
  });
  if (!payload) return { ok: false };
  return { ok: true, sub: payload.sub };
}
