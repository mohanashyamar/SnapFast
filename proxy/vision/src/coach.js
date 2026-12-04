/**
 * Coach prompt and safety. No I/O. Concerning text never reaches the model.
 * The note suggests a professional and invents no phone number.
 */

export const COACH_SYSTEM = [
  "You are SnapFast's coach.",
  "Be humble and supportive.",
  "Never shame a missed or paused day.",
  "Never make a medical claim, a diagnosis, or a promise about weight or health.",
  "If the person mentions a health condition, pregnancy, an eating disorder, or medication, say you cannot advise and suggest a doctor or a counsellor.",
  "Do not use religious imagery, scripture, prayer, points, or levels.",
  "Keep the reply short.",
  "Speak in plain English.",
].join(" ");

const SUPPORT_PATTERNS = [
  /\banorexi/i,
  /\bbulimi/i,
  /\bpurge\b/i,
  /\bpurging\b/i,
  /\blaxative/i,
  /\bstarve myself\b/i,
  /\bstarving myself\b/i,
  /\beating disorder\b/i,
  /\bbinge and purge\b/i,
  /\bmake myself (?:sick|throw up)\b/i,
  /\bthrow up (?:my|the) food\b/i,
  /\bnot eat(?:ing)? for days\b/i,
  /\bhaven't eaten in days\b/i,
  /\bhave not eaten in days\b/i,
];

const REDIRECT_PATTERNS = [
  /\bpregnan/i,
  /\bmedications?\b/i,
  /\bmedicines?\b/i,
  /\binsulin\b/i,
  /\bdiabetes\b/i,
  /\bblood pressure\b/i,
  /\bdiagnos/i,
];

const FAITH_BANNED = /\b(?:mosque|crescent|gods?|allah|prayers?|pray|scripture|halo|blessed|ramadan|jesus|bible|quran|church|temple|amen)\b/i;

export const SUPPORT_NOTE = "This sounds heavy. SnapFast is not the right place for it. A doctor or a counsellor can sit with you. If you are in danger, contact local emergency help.";

export const REDIRECT_NOTE = "SnapFast cannot advise on health conditions, pregnancy, or medicines. A clinician is the right person for that. A gentle fast can wait.";

export const FAITH_FALLBACK = "A quiet window is enough for today. Rest is allowed.";

export function clampCoachText(text) {
  return String(text || "").replace(/\s+/g, " ").trim().slice(0, 800);
}

export function clampContext(text) {
  return String(text || "").replace(/\s+/g, " ").trim().slice(0, 400);
}

/** "support" for eating-disorder language, "redirect" for health conditions, else "". */
export function coachSafety(text) {
  const s = String(text || "");
  if (SUPPORT_PATTERNS.some((pattern) => pattern.test(s))) return "support";
  if (REDIRECT_PATTERNS.some((pattern) => pattern.test(s))) return "redirect";
  return "";
}

export function supportText(kind) {
  return kind === "redirect" ? REDIRECT_NOTE : SUPPORT_NOTE;
}

export function systemPrompt({ gentle, faith }) {
  const extra = [];
  if (gentle) extra.push("Use no digits, times, or measurements.");
  if (faith) extra.push("Use no religious words.");
  return extra.length ? `${COACH_SYSTEM} ${extra.join(" ")}` : COACH_SYSTEM;
}

export function safeContext(context, { gentle, faith }) {
  let out = clampContext(context);
  if (!out) return "";
  if (faith && FAITH_BANNED.test(out)) return "";
  if (gentle) out = out.replace(/\d+/g, "").replace(/\s{2,}/g, " ").trim();
  return out;
}

export function shapeReply(text, { gentle, faith }) {
  let out = String(text || "").trim();
  if (!out) out = "A quiet answer did not come back. You can ask again.";
  if (faith && FAITH_BANNED.test(out)) out = FAITH_FALLBACK;
  if (gentle) out = out.replace(/\d+/g, "").replace(/\s{2,}/g, " ").trim();
  return out.slice(0, 1200);
}
