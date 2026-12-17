# Vision cost and accuracy harness

`tools/vision-harness` sends a fixed set of synthetic samples to the vision proxy and writes a markdown report. The samples are original text and a generated 1-pixel PNG. They are not user photos.

The report records, for each call:

- model
- input and output tokens, when the proxy returns them
- latency
- an estimated cost
- whether the reply matched the reference food flag, name, and calorie value

The prices in `tools/vision-harness/score.mjs` are planning estimates so two runs can be compared. They are not an invoice. Edit `PRICE_PER_MILLION` when the model price changes.

## Run

From the repository root:

```sh
node --test tools/vision-harness/score.test.mjs
```

That test does not call the network.

A live run reads the proxy URL and token from the environment. Do not commit them.

```sh
export VISION_PROXY_URL="https://your-worker.example"
export VISION_PROXY_TOKEN="the dev key"
node tools/vision-harness/run.mjs --out tools/vision-harness/out/report.md
```

The token is sent as `X-SnapFast-Key` for a local Worker with `APP_CHECK_MODE=off`. Production ignores that header and `X-SnapFast-Uid`. Quota follows the verified Firebase uid. The script adds `X-SnapFast-Harness: 1`, which asks the proxy to include token usage on that response. The normal app response does not include usage.

If either variable is missing, or the URL is not `https`, the script writes a report that says no calls were sent and exits 0. Reports under `tools/vision-harness/out/` are gitignored.

The three samples are a blank pixel (expect not food), a typed "bowl of steamed rice", and a synthetic oats-label hint. A live model will not match the reference calories exactly. The report is the measurement. It does not fail the build.

## Proxy limits

Each identity (Firebase uid, otherwise IP) has its own per-minute limit. One person's limit does not block another person. `TOKEN_CAP` bounds `max_output_tokens` on every model call, and values above 2048 are clamped. See `proxy/vision/README.md`.
