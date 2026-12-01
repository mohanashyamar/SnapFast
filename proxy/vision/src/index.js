/**
 * SnapFast vision proxy entry.
 * Cloudflare Workers registers every named export that looks like a handler.
 * This file exports only the default fetch handler so /health is not served
 * by an extra named handler (handlers: ["fetch", "handleRequest"]).
 *
 * Request logic lives in handler.js. Meal bytes, dish names, and secrets
 * are not logged or stored here.
 *
 * This Worker is not deployed by CI. There is no live URL until you follow README.md.
 */

import { handleRequest } from "./handler.js";

export default {
  async fetch(request, env) {
    return handleRequest(request, env);
  },
};
