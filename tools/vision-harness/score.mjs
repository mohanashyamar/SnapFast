/**
 * Pure scoring for the vision harness. No network and no secrets.
 * Prices are planning estimates for comparison, not an invoice.
 */

export const PRICE_PER_MILLION = {
  default: { input: 2, output: 10 },
  "grok-4.3": { input: 2, output: 10 },
  "grok-4.7": { input: 3, output: 15 },
};

export function estimateCost(model, inputTokens, outputTokens, prices = PRICE_PER_MILLION) {
  if (inputTokens == null && outputTokens == null) return null;
  const price = prices[model] || prices.default;
  const input = Number(inputTokens) || 0;
  const output = Number(outputTokens) || 0;
  return (input * price.input + output * price.output) / 1_000_000;
}

function numberOrNull(value) {
  const n = Number(value);
  return Number.isFinite(n) ? n : null;
}

export function scoreSample(sample, result) {
  const ref = sample?.reference || {};
  const foodOk = typeof result?.is_food === "boolean" ? result.is_food === Boolean(ref.is_food) : false;
  const name = String(result?.items?.[0]?.name || result?.name || "").toLowerCase();
  const want = String(ref.name || "").toLowerCase();
  const nameOk = want ? name.includes(want) : true;
  const got = numberOrNull(result?.items?.[0]?.calories ?? result?.calories);
  const expected = numberOrNull(ref.calories);
  const calorieError = got == null || expected == null ? null : Math.abs(got - expected);
  return { foodOk, nameOk, calorieError };
}

function cell(value) {
  if (value == null || value === "") return "n/a";
  return String(value).replace(/\|/g, "/");
}

export function renderReport({ samples, rows, skipped, reason }) {
  const list = rows || [];
  const lines = [
    "# Vision harness",
    "",
    "Synthetic samples only. Costs are estimates for comparison, not an invoice. No user photos are included.",
    "",
  ];
  if (skipped) {
    lines.push(`No calls were sent. ${reason || "Set VISION_PROXY_URL and VISION_PROXY_TOKEN to run the samples."}`);
    lines.push("");
    lines.push(`Samples ready: ${(samples || []).length}.`);
    lines.push("");
    return lines.join("\n");
  }
  const scored = list.filter((row) => !row.error);
  const food = scored.filter((row) => row.foodOk).length;
  const names = scored.filter((row) => row.nameOk).length;
  const calorieRows = scored.filter((row) => row.calorieError != null);
  const calorieMean = calorieRows.length
    ? (calorieRows.reduce((sum, row) => sum + row.calorieError, 0) / calorieRows.length).toFixed(1)
    : "n/a";
  lines.push(`Samples: ${list.length}. Food match: ${food}/${scored.length || 0}. Name match: ${names}/${scored.length || 0}. Mean calorie error: ${calorieMean}.`);
  lines.push("");
  lines.push("| Sample | Kind | Model | Input tokens | Output tokens | Latency ms | Estimated USD | Food | Name | Calorie error | Note |");
  lines.push("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |");
  for (const row of list) {
    const cost = row.cost == null ? "n/a" : Number(row.cost).toFixed(6);
    lines.push([
      cell(row.id),
      cell(row.kind),
      cell(row.model),
      cell(row.input_tokens),
      cell(row.output_tokens),
      cell(row.latency_ms),
      cost,
      row.error ? "n/a" : row.foodOk ? "yes" : "no",
      row.error ? "n/a" : row.nameOk ? "yes" : "no",
      cell(row.calorieError),
      cell(row.error),
    ].join(" | ").replace(/^/, "| ").replace(/$/, " |"));
  }
  lines.push("");
  return lines.join("\n");
}
