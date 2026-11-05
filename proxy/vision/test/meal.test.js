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

test("instruction forbids invented macros and stays faith-neutral", () => {
  const p = INSTRUCTION.toLowerCase();
  assert.equal(p.includes("do not invent"), true);
  assert.equal(p.includes("is_food=false"), true);
  for (const word of ["allah", "ramadan", "bible", "quran"]) assert.equal(p.includes(word), false);
});
