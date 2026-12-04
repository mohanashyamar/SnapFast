import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { estimateCost, renderReport, scoreSample } from "./score.mjs";

const here = dirname(fileURLToPath(import.meta.url));

test("cost is an estimate from tokens and a missing usage stays empty", () => {
  assert.equal(estimateCost("grok-4.3", 1_000_000, 0), 2);
  assert.equal(estimateCost("grok-4.3", 0, 1_000_000), 10);
  assert.equal(estimateCost("grok-4.3", null, null), null);
  assert.equal(estimateCost("unknown-model", 1_000_000, 0), 2);
});

test("accuracy compares food, name, and calories to the reference", () => {
  const sample = { reference: { is_food: true, name: "rice", calories: 200 } };
  const hit = scoreSample(sample, { is_food: true, items: [{ name: "Steamed rice", calories: 210 }] });
  assert.equal(hit.foodOk, true);
  assert.equal(hit.nameOk, true);
  assert.equal(hit.calorieError, 10);
  const miss = scoreSample(sample, { is_food: false, items: [] });
  assert.equal(miss.foodOk, false);
  assert.equal(miss.nameOk, false);
  assert.equal(miss.calorieError, null);
  const blank = scoreSample({ reference: { is_food: false, name: "" } }, { is_food: false, items: [] });
  assert.equal(blank.foodOk, true);
  assert.equal(blank.nameOk, true);
});

test("the markdown report names the model, tokens, latency, cost, and accuracy", () => {
  const markdown = renderReport({
    samples: [{ id: "rice" }],
    skipped: false,
    rows: [{
      id: "rice",
      kind: "text",
      model: "grok-4.3",
      input_tokens: 1000,
      output_tokens: 80,
      latency_ms: 420,
      cost: estimateCost("grok-4.3", 1000, 80),
      foodOk: true,
      nameOk: true,
      calorieError: 10,
      error: "",
    }],
  });
  assert.match(markdown, /grok-4.3/);
  assert.match(markdown, /1000/);
  assert.match(markdown, /420/);
  assert.match(markdown, /0.002800/);
  assert.match(markdown, /rice/);
  assert.match(markdown, /not an invoice/);
  const skipped = renderReport({ samples: [{ id: "rice" }], skipped: true, rows: [] });
  assert.match(skipped, /No calls were sent/);
  assert.equal(skipped.includes("sk-"), false);
});

test("bundled samples are synthetic and carry no secret or user photo", () => {
  const raw = readFileSync(join(here, "samples.json"), "utf8");
  const doc = JSON.parse(raw);
  assert.equal(doc.samples.length >= 3, true);
  const kinds = new Set(doc.samples.map((sample) => sample.kind));
  assert.equal(kinds.has("photo") && kinds.has("text") && kinds.has("label"), true);
  assert.equal(/sk-|xai-|AIza|Bearer /.test(raw), false);
  assert.equal(raw.includes("@"), false);
  for (const sample of doc.samples) {
    assert.equal(sample.reference && "is_food" in sample.reference, true);
    if (sample.image_base64) assert.equal(sample.image_base64.length < 500, true);
  }
});
