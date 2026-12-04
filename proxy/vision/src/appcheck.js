/**
 * Optional Firebase App Check JWT check. Off unless APP_CHECK_VERIFY=true.
 * Uses the public JWKS. No secret is read from the token.
 */

function b64url(part) {
  const pad = part.length % 4 === 0 ? "" : "=".repeat(4 - (part.length % 4));
  const text = part.replace(/-/g, "+").replace(/_/g, "/") + pad;
  const bytes = Uint8Array.from(atob(text), (c) => c.charCodeAt(0));
  return new TextDecoder().decode(bytes);
}

function b64urlBytes(part) {
  const pad = part.length % 4 === 0 ? "" : "=".repeat(4 - (part.length % 4));
  const text = part.replace(/-/g, "+").replace(/_/g, "/") + pad;
  return Uint8Array.from(atob(text), (c) => c.charCodeAt(0));
}

export async function verifyFirebaseAppCheck(token, env, fetchImpl = fetch) {
  const project = String(env.FIREBASE_PROJECT_NUMBER || "");
  if (!project || typeof token !== "string") return false;
  const parts = token.split(".");
  if (parts.length !== 3) return false;
  let header;
  let payload;
  try {
    header = JSON.parse(b64url(parts[0]));
    payload = JSON.parse(b64url(parts[1]));
  } catch {
    return false;
  }
  const iss = `https://firebaseappcheck.googleapis.com/${project}`;
  const aud = `projects/${project}`;
  const audience = Array.isArray(payload.aud) ? payload.aud : [payload.aud];
  if (payload.iss !== iss || !audience.includes(aud)) return false;
  if (typeof payload.exp !== "number" || payload.exp * 1000 <= Date.now()) return false;
  if (!header.kid) return false;
  const response = await fetchImpl("https://firebaseappcheck.googleapis.com/v1/jwks");
  if (!response.ok) return false;
  const jwks = await response.json();
  const jwk = (jwks.keys || []).find((key) => key.kid === header.kid);
  if (!jwk) return false;
  const key = await crypto.subtle.importKey(
    "jwk",
    jwk,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["verify"],
  );
  const data = new TextEncoder().encode(`${parts[0]}.${parts[1]}`);
  return crypto.subtle.verify("RSASSA-PKCS1-v1_5", key, b64urlBytes(parts[2]), data);
}
