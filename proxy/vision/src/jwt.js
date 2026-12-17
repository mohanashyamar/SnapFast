/**
 * RS256 JWT checks for Firebase App Check and Firebase Auth ID tokens.
 * The signature is verified with Web Crypto against a Google JWKS document.
 * Claim checks run only after the signature matches. Algorithms other than
 * RS256, including "none", are rejected.
 */

const SKEW_MS = 5 * 60 * 1000;
const cache = new Map();

export const APP_CHECK_JWKS = "https://firebaseappcheck.googleapis.com/v1/jwks";
export const AUTH_JWKS = "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";

export function clearJwksCache() {
  cache.clear();
}

function b64urlJson(part) {
  const pad = part.length % 4 === 0 ? "" : "=".repeat(4 - (part.length % 4));
  const text = part.replace(/-/g, "+").replace(/_/g, "/") + pad;
  const bytes = Uint8Array.from(atob(text), (c) => c.charCodeAt(0));
  return JSON.parse(new TextDecoder().decode(bytes));
}

function b64urlBytes(part) {
  const pad = part.length % 4 === 0 ? "" : "=".repeat(4 - (part.length % 4));
  const text = part.replace(/-/g, "+").replace(/_/g, "/") + pad;
  return Uint8Array.from(atob(text), (c) => c.charCodeAt(0));
}

function audiences(aud) {
  if (typeof aud === "string") return [aud];
  if (Array.isArray(aud) && aud.every((item) => typeof item === "string")) return aud;
  return [];
}

async function loadKeys(url, fetchImpl, force) {
  const hit = cache.get(url);
  if (!force && hit && hit.exp > Date.now()) return hit.keys;
  const response = await fetchImpl(url, { method: "GET" });
  if (!response || !response.ok) return null;
  const body = await response.json();
  const keys = Array.isArray(body?.keys) ? body.keys : [];
  cache.set(url, { keys, exp: Date.now() + 60 * 60 * 1000 });
  return keys;
}

async function keyFor(url, kid, fetchImpl) {
  if (!/^[A-Za-z0-9_-]{1,128}$/.test(kid)) return null;
  let keys = await loadKeys(url, fetchImpl, false);
  let jwk = (keys || []).find((key) => key && key.kid === kid && key.kty === "RSA" && key.n && key.e);
  if (!jwk) {
    keys = await loadKeys(url, fetchImpl, true);
    jwk = (keys || []).find((key) => key && key.kid === kid && key.kty === "RSA" && key.n && key.e);
  }
  if (!jwk) return null;
  if (jwk.alg && jwk.alg !== "RS256") return null;
  return crypto.subtle.importKey(
    "jwk",
    { kty: "RSA", n: jwk.n, e: jwk.e, alg: "RS256", ext: true },
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["verify"],
  );
}

/**
 * Verifies an RS256 JWT. `check` receives the payload and the current time in
 * ms and returns true when the claims belong to this project. Returns the
 * payload, or null when any check fails.
 */
export async function verifyRs256(token, { jwksUrl, fetchImpl = fetch, now = Date.now(), check }) {
  if (typeof token !== "string" || token.length < 20 || token.length > 8192) return null;
  const parts = token.split(".");
  if (parts.length !== 3 || parts.some((part) => !part)) return null;
  let header;
  let payload;
  try {
    header = b64urlJson(parts[0]);
    payload = b64urlJson(parts[1]);
  } catch {
    return null;
  }
  if (!header || header.alg !== "RS256" || header.typ !== "JWT" || typeof header.kid !== "string") return null;
  if (header.crit) return null;
  let key;
  try {
    key = await keyFor(jwksUrl, header.kid, fetchImpl);
  } catch {
    return null;
  }
  if (!key) return null;
  let signatureOk = false;
  try {
    const data = new TextEncoder().encode(`${parts[0]}.${parts[1]}`);
    signatureOk = await crypto.subtle.verify("RSASSA-PKCS1-v1_5", key, b64urlBytes(parts[2]), data);
  } catch {
    return null;
  }
  if (!signatureOk) return null;
  if (!payload || typeof payload !== "object") return null;
  if (typeof payload.exp !== "number" || payload.exp * 1000 + SKEW_MS <= now) return null;
  if (typeof payload.nbf === "number" && payload.nbf * 1000 - SKEW_MS > now) return null;
  try {
    if (!check(payload, now)) return null;
  } catch {
    return null;
  }
  return payload;
}

export function audienceIncludes(payload, expected) {
  return audiences(payload.aud).includes(expected);
}
