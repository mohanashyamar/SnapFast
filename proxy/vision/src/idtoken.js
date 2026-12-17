/**
 * Firebase Auth ID token verification.
 * Checks RS256 against Google's securetoken JWKS, then iss, aud, exp, iat,
 * auth_time, and sub. The uid used for quotas is this verified sub.
 */

import { AUTH_JWKS, audienceIncludes, verifyRs256 } from "./jwt.js";

export function projectIdOk(env) {
  return /^[a-z][a-z0-9-]{4,28}[a-z0-9]$/.test(String(env?.FIREBASE_PROJECT_ID || ""));
}

export async function verifyFirebaseIdToken(token, env, fetchImpl = fetch, deps = {}) {
  const project = String(env?.FIREBASE_PROJECT_ID || "");
  if (!projectIdOk(env)) return { ok: false };
  const payload = await verifyRs256(token, {
    jwksUrl: AUTH_JWKS,
    fetchImpl,
    now: deps.now || Date.now(),
    check(claims, now) {
      if (claims.iss !== `https://securetoken.google.com/${project}`) return false;
      if (!audienceIncludes(claims, project)) return false;
      if (typeof claims.sub !== "string" || !claims.sub || claims.sub.length > 128) return false;
      if (claims.user_id !== undefined && claims.user_id !== claims.sub) return false;
      if (typeof claims.iat !== "number" || claims.iat * 1000 - 5 * 60 * 1000 > now) return false;
      if (typeof claims.auth_time !== "number" || claims.auth_time * 1000 - 5 * 60 * 1000 > now) return false;
      return true;
    },
  });
  if (!payload) return { ok: false };
  return { ok: true, uid: payload.sub };
}
