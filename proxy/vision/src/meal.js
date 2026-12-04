/**
 * SnapFast meal-vision contract. Faith-neutral, English only.
 * Keep the instruction aligned with VisionPrompts in the Android app.
 * Parsers must drop items when the photo is not food — never invent a Mixed meal.
 */

export const INSTRUCTION = `You are SnapFast's meal estimator. Analyze ONLY whether the photo shows edible food
intended to be eaten now (a meal, snack, drink, or packaged food).

Rules:
- If the image is NOT food (fabric, furniture, people, scenery, documents, empty table,
  pets, etc.), set is_food=false, items=[], confidence<=0.2, and a short reject_reason.
  Do NOT invent a dish or macros.
- If food is unclear, too dark, or heavily occluded, set is_food=true only if you are
  reasonably sure; otherwise is_food=false or needs_user_review=true with empty or
  partial items. Never invent precise macros when unsure — use -1 for any macro you
  will not stand behind and set needs_user_review=true.
- Names in plain English. Prefer common dish names. cuisine_hint is one of:
  gulf, us, uk, de, fr, es, br, mx, tr, id, in_n, in_s, jp, or an empty string.
- Respect dietary context only if the user hint asks for it (for example vegetarian).
  Do not add religious symbols or faith branding in any field.
- Up to 8 items. List each distinct food you can see. A thali, mezze, or mixed plate
  must not be collapsed into one item. If more than 8 foods are visible, keep the 8 largest.
- Estimate grams from visible volume. When a plate, bowl, spoon, fork, or hand is visible,
  use it as a scale. A typical dinner plate is about 25 cm across. Use -1 for any weight
  or macro you will not stand behind.
- Drinks: treat millilitres as grams (1 ml = 1 g) and name the drink. A sauce, oil, or ghee
  that is visibly separate is its own item. Do not add oil the photo does not show.
- Packaged food: when a nutrition facts label is readable, copy calories, protein,
  carbohydrate, fat, fiber, sugar, and sodium from that label for the printed serving,
  and set grams to that serving. Do not replace printed numbers with a visual guess.
  Use 0 for fiber, sugar, or sodium when the label does not print them.
- Estimates are approximate wellness figures, not medical advice.
- Reply with JSON matching the schema only.`;

export const MAX_ITEMS = 8;

export const MEAL_SCHEMA = {
  type: "object",
  additionalProperties: false,
  required: ["is_food", "needs_user_review", "confidence", "reject_reason", "cuisine_hint", "items"],
  properties: {
    is_food: { type: "boolean" },
    needs_user_review: { type: "boolean" },
    confidence: { type: "number" },
    reject_reason: { type: "string" },
    cuisine_hint: { type: "string" },
    items: {
      type: "array",
      items: {
        type: "object",
        additionalProperties: false,
        required: ["name", "grams", "calories", "protein_g", "carbs_g", "fat_g"],
        properties: {
          name: { type: "string" },
          grams: { type: "integer" },
          calories: { type: "integer" },
          protein_g: { type: "number" },
          carbs_g: { type: "number" },
          fat_g: { type: "number" },
          fiber_g: { type: "number" },
          sugar_g: { type: "number" },
          sodium_mg: { type: "number" },
        },
      },
    },
  },
};

export function userText(hint, cuisine) {
  const lines = [];
  if (cuisine) lines.push(`The user usually eats ${cuisine} cuisine. Prefer its dish names when plausible.`);
  if (hint) lines.push(`User hint: ${hint}`);
  lines.push("Reply with the meal JSON only.");
  return lines.join("\n");
}

export function extractModelText(data) {
  if (data && typeof data.output_text === "string" && data.output_text.trim()) return data.output_text;
  const chunks = [];
  for (const item of data?.output || []) {
    for (const part of item?.content || []) {
      if (typeof part?.text === "string") chunks.push(part.text);
    }
  }
  if (chunks.length) return chunks.join("");
  const choice = data?.choices?.[0]?.message?.content;
  if (typeof choice === "string") return choice;
  return "";
}

function extractJson(raw) {
  const trimmed = String(raw || "").trim();
  const fence = trimmed.match(/```(?:json)?\s*([\s\S]*?)```/);
  const body = (fence ? fence[1] : trimmed).trim();
  const start = body.indexOf("{");
  const end = body.lastIndexOf("}");
  if (start < 0 || end <= start) throw new Error("no json");
  return body.slice(start, end + 1);
}

function nonNegative(v) {
  const n = num(v, 0);
  return n < 0 ? 0 : n;
}

function num(v, fallback = 0) {
  const n = Number(v);
  return Number.isFinite(n) ? n : fallback;
}

/** The old on-device fallback: Mixed meal, 350 g, 500 kcal, P25/C55/F18. Never return it. */
export function isSilentMixedMeal(it) {
  const name = String(it?.name || "").trim().toLowerCase();
  if (name !== "mixed meal") return false;
  return Math.round(num(it.grams)) === 350
    && Math.round(num(it.calories)) === 500
    && Math.abs(num(it.protein_g) - 25) < 0.05
    && Math.abs(num(it.carbs_g) - 55) < 0.05
    && Math.abs(num(it.fat_g) - 18) < 0.05;
}

/**
 * Force the public contract. Non-food always returns items: [] so a model
 * cannot smuggle Mixed-meal macros through a blanket or empty table.
 */
export function normalizeMeal(raw) {
  const o = typeof raw === "string" ? JSON.parse(extractJson(raw)) : raw;
  if (!o || typeof o !== "object" || Array.isArray(o)) throw new Error("bad meal");
  const explicit = Object.prototype.hasOwnProperty.call(o, "is_food");
  const rawItems = Array.isArray(o.items) ? o.items : [];
  const isFood = explicit ? o.is_food === true : rawItems.length > 0;
  if (!isFood) {
    return {
      is_food: false,
      needs_user_review: false,
      confidence: Math.min(Math.max(num(o.confidence, 0), 0), 0.2),
      reject_reason: typeof o.reject_reason === "string" && o.reject_reason.trim() ? o.reject_reason.trim() : "not food",
      cuisine_hint: null,
      items: [],
    };
  }
  const kept = rawItems.filter((it) => !isSilentMixedMeal(it)).slice(0, MAX_ITEMS);
  if (rawItems.length > 0 && kept.length === 0) {
    return {
      is_food: false,
      needs_user_review: false,
      confidence: Math.min(Math.max(num(o.confidence, 0), 0), 0.2),
      reject_reason: "not food",
      cuisine_hint: null,
      items: [],
    };
  }
  const items = kept.map((it) => ({
    name: String(it?.name || "Food").slice(0, 80),
    grams: Math.max(0, Math.round(num(it?.grams, 0))),
    calories: Math.round(num(it?.calories, -1)),
    protein_g: num(it?.protein_g, -1),
    carbs_g: num(it?.carbs_g, -1),
    fat_g: num(it?.fat_g, -1),
    fiber_g: nonNegative(it?.fiber_g),
    sugar_g: nonNegative(it?.sugar_g),
    sodium_mg: nonNegative(it?.sodium_mg),
  }));
  const unknown = items.length === 0 || items.some((it) => it.calories < 0 || it.protein_g < 0 || it.carbs_g < 0 || it.fat_g < 0);
  let confidence = Math.min(Math.max(num(o.confidence, 0.6), 0), 1);
  const needsReview = o.needs_user_review === true || confidence < 0.45 || unknown;
  return {
    is_food: true,
    needs_user_review: needsReview,
    confidence,
    reject_reason: null,
    cuisine_hint: typeof o.cuisine_hint === "string" && o.cuisine_hint.trim() ? o.cuisine_hint.trim() : null,
    items,
  };
}
