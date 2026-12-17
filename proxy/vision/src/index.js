/**
 * SnapFast vision proxy entry.
 * Cloudflare Workers registers every named export that looks like a handler.
 * This file exports only the default fetch handler so /health is not served
 * by an extra named handler (handlers: ["fetch", "handleRequest"]).
 *
 * Request logic lives in handler.js. Meal bytes, dish names, and secrets
 * are not logged or stored here.
 *
 * CI does not deploy this Worker. The live host is documented in README.md.
 */

import { handleRequest } from "./handler.js";
import { VisionQuota } from "./quota.js";

export { VisionQuota };

export default {
  async fetch(request, env) {
    return handleRequest(request, env);
  },
};
