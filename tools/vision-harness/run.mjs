#!/usr/bin/env node
/**
 * Runs the synthetic vision samples through the proxy and writes a markdown report.
 * VISION_PROXY_URL and VISION_PROXY_TOKEN come from the environment. Nothing here is a secret.
 */
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { estimateCost, renderReport, scoreSample } from "./score.mjs";

const here = dirname(fileURLToPath(import.meta.url));
const samplesDoc = JSON.parse(readFileSync(join(here, "samples.json"), "utf8"));

function arg(name, fallback) {
  const index = process.argv.indexOf(name);
  return index >= 0 && process.argv[index + 1] ? process.argv[index + 1] : fallback;
}

function endpoint(url, sample) {
  const base = url.endsWith("/") ? url.slice(0, -1) : url;
  return base;
}

function bodyFor(sample) {
  if (sample.kind === "text") {
    return { provider: "grok", kind: "meal_text", text: sample.text };
  }
  return {
    provider: "grok",
    kind: sample.kind === "label" ? "nutrition_label" : "meal_photo",
    image_base64: sample.image_base64,
    mime_type: sample.mime_type || "image/jpeg",
    hint: sample.hint || "",
  };
}

async function callSample(url, token, uid, sample) {
  const started = Date.now();
  const headers = {
    "Content-Type": "application/json",
    Accept: "application/json",
    "X-SnapFast-Harness": "1",
  };
  if (token) headers["X-SnapFast-Key"] = token;
  if (uid) headers["X-SnapFast-Uid"] = uid;
  const res = await fetch(endpoint(url), {
    method: "POST",
    headers,
    body: JSON.stringify(bodyFor(sample)),
    signal: AbortSignal.timeout(30000),
  });
  const latency = Date.now() - started;
  let data = {};
  try {
    data = await res.json();
  } catch {
    data = {};
  }
  if (!res.ok) {
    return {
      id: sample.id,
      kind: sample.kind,
      model: null,
      input_tokens: null,
      output_tokens: null,
      latency_ms: latency,
      cost: null,
      foodOk: false,
      nameOk: false,
      calorieError: null,
      error: typeof data.error === "string" ? data.error : `http_${res.status}`,
    };
  }
  const usage = data.usage || {};
  const score = scoreSample(sample, data);
  return {
    id: sample.id,
    kind: sample.kind,
    model: usage.model || null,
    input_tokens: usage.input_tokens ?? null,
    output_tokens: usage.output_tokens ?? null,
    latency_ms: usage.latency_ms ?? latency,
    cost: estimateCost(usage.model, usage.input_tokens ?? null, usage.output_tokens ?? null),
    ...score,
    error: "",
  };
}

async function main() {
  const url = process.env.VISION_PROXY_URL || "";
  const token = process.env.VISION_PROXY_TOKEN || "";
  const uid = process.env.VISION_PROXY_UID || "";
  const out = arg("--out", join(here, "out", "report.md"));
  let markdown;
  if (!url || !token) {
    markdown = renderReport({
      samples: samplesDoc.samples,
      skipped: true,
      reason: "Set VISION_PROXY_URL and VISION_PROXY_TOKEN. The token is sent as X-SnapFast-Key and is not stored.",
    });
  } else if (!url.startsWith("https://")) {
    markdown = renderReport({
      samples: samplesDoc.samples,
      skipped: true,
      reason: "VISION_PROXY_URL must start with https://.",
    });
  } else {
    const rows = [];
    for (const sample of samplesDoc.samples) {
      try {
        rows.push(await callSample(url, token, uid, sample));
      } catch (error) {
        rows.push({
          id: sample.id,
          kind: sample.kind,
          model: null,
          input_tokens: null,
          output_tokens: null,
          latency_ms: null,
          cost: null,
          foodOk: false,
          nameOk: false,
          calorieError: null,
          error: error?.name === "TimeoutError" ? "timeout" : "network",
        });
      }
    }
    markdown = renderReport({ samples: samplesDoc.samples, rows, skipped: false });
  }
  mkdirSync(dirname(out), { recursive: true });
  writeFileSync(out, markdown);
  process.stdout.write(markdown);
}

const invoked = process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1];
if (invoked) {
  main().catch((error) => {
    process.stderr.write("vision harness failed\n");
    process.exitCode = 1;
  });
}
