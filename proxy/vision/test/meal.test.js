import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { INSTRUCTION, extractModelText, normalizeMeal } from "../src/meal.js";

const root = join(dirname(fileURLToPath(import.meta.url)), "../../..");
const blanket = JSON.parse(readFileSync(join(root, "app/src/test/resources/vision/blanket-reject.json"), "utf8"));

test("blanket fixture is not food and loses invented macros", () => {
  const meal = normalizeMeal(blanket);
  assert.equal(meal.is_food, false);
  assert.deepEqual(meal.items, []);
  assert.equal(meal.confidence <= 0.2, true);
  assert.equal(meal.reject_reason, "fabric, not a meal");
  assert.equal(JSON.stringify(meal).includes("Mixed meal"), false);
  assert.equal(JSON.stringify(meal).includes("500"), false);
});

test("food json is kept and low confidence asks for review", () => {
  const food = normalizeMeal({
    is_food: true,
    needs_user_review: false,
    confidence: 0.9,
    reject_reason: "",
    cuisine_hint: "gulf",
    items: [{ name: "Rice", grams: 180, calories: 230, protein_g: 4, carbs_g: 50, fat_g: 0.5 }],
  });
  assert.equal(food.is_food, true);
  assert.equal(food.items.length, 1);
  assert.equal(food.items[0].calories, 230);
  assert.equal(food.needs_user_review, false);

  const unsure = normalizeMeal({
    is_food: true,
    confidence: 0.2,
    items: [{ name: "Plate", grams: 100, calories: -1, protein_g: -1, carbs_g: -1, fat_g: -1 }],
  });
  assert.equal(unsure.needs_user_review, true);
  assert.equal(unsure.items[0].calories, -1);
});

test("responses payload text is extracted", () => {
  const text = extractModelText({
    output: [{ type: "message", content: [{ type: "output_text", text: '{"is_food":false,"items":[]}' }] }],
  });
  assert.equal(normalizeMeal(text).is_food, false);
  assert.deepEqual(normalizeMeal(text).items, []);
});

test("silent Mixed meal macros are dropped", () => {
  const only = normalizeMeal({
    is_food: true,
    confidence: 0.95,
    items: [{ name: "Mixed meal", grams: 350, calories: 500, protein_g: 25, carbs_g: 55, fat_g: 18 }],
  });
  assert.equal(only.is_food, false);
  assert.deepEqual(only.items, []);
  assert.equal(JSON.stringify(only).includes("500"), false);

  const kept = normalizeMeal({
    is_food: true,
    confidence: 0.9,
    cuisine_hint: "gulf",
    items: [
      { name: "Mixed meal", grams: 350, calories: 500, protein_g: 25, carbs_g: 55, fat_g: 18 },
      { name: "Rice", grams: 180, calories: 230, protein_g: 4, carbs_g: 50, fat_g: 0.5 },
    ],
  });
  assert.equal(kept.is_food, true);
  assert.equal(kept.items.length, 1);
  assert.equal(kept.items[0].name, "Rice");
  assert.equal(kept.items[0].calories, 230);
});

test("instruction forbids invented macros and stays faith-neutral", () => {
  const p = INSTRUCTION.toLowerCase();
  assert.equal(p.includes("do not invent"), true);
  assert.equal(p.includes("is_food=false"), true);
  assert.equal(p.includes("up to 8 items"), true);
  assert.equal(p.includes("nutrition facts"), true);
  assert.equal(p.includes("do not add oil"), true);
  for (const word of ["allah", "ramadan", "bible", "quran"]) assert.equal(p.includes(word), false);
});

test("more than eight foods keep the first eight", () => {
  const items = Array.from({ length: 9 }, (_, i) => ({
    name: `Food ${i + 1}`, grams: 40, calories: 50, protein_g: 2, carbs_g: 6, fat_g: 1,
  }));
  const meal = normalizeMeal({ is_food: true, confidence: 0.9, items });
  assert.equal(meal.items.length, 8);
  assert.equal(meal.items[0].name, "Food 1");
  assert.equal(meal.items[7].name, "Food 8");
});
