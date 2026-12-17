/**
 * Atomic quota counters.
 * One Durable Object applies every reserve and release, so two requests cannot
 * both pass the last remaining slot. Tests use MemoryQuotaNamespace, which
 * serializes the same mutation.
 */

export function releaseOne(map, key) {
  const n = map.get(key) || 0;
  if (n <= 1) map.delete(key);
  else map.set(key, n - 1);
}

export function mutate(map, op) {
  if (!op || op.action === "reserve") {
    const applied = [];
    for (const slot of op?.slots || []) {
      const cap = Number(slot.cap);
      if (!(cap > 0)) continue;
      const n = map.get(slot.key) || 0;
      if (n >= cap) {
        for (const key of applied) releaseOne(map, key);
        return { ok: false, blocked: slot.key };
      }
      map.set(slot.key, n + 1);
      applied.push(slot.key);
    }
    return { ok: true, keys: applied };
  }
  if (op.action === "release") {
    for (const key of op.keys || []) releaseOne(map, key);
    return { ok: true };
  }
  return { ok: false };
}

function sweep(map, day) {
  if (map.size < 4000) return;
  for (const key of map.keys()) {
    if (!key.includes(day) && !key.includes(":rl:")) map.delete(key);
  }
}

export class VisionQuota {
  constructor(state) {
    this.state = state;
    this.map = new Map();
    const load = async () => {
      const stored = await state.storage.get("counters");
      if (stored && typeof stored === "object") this.map = new Map(Object.entries(stored));
    };
    this.ready = typeof state.blockConcurrencyWhile === "function"
      ? state.blockConcurrencyWhile(load)
      : load();
  }

  async fetch(input, init) {
    await this.ready;
    const request = input instanceof Request ? input : new Request(input, init);
    const op = await request.json();
    const result = mutate(this.map, op);
    sweep(this.map, new Date().toISOString().slice(0, 10));
    await this.state.storage.put("counters", Object.fromEntries(this.map));
    return Response.json(result);
  }
}

export class MemoryQuotaNamespace {
  constructor() {
    this.map = new Map();
    this.chain = Promise.resolve();
  }

  idFromName() {
    return "snapfast-vision";
  }

  get() {
    return {
      fetch: (input, init) => {
        const request = input instanceof Request ? input : new Request(input, init);
        const run = this.chain.then(async () => {
          const op = await request.json();
          return mutate(this.map, op);
        });
        this.chain = run.then(() => {}, () => {});
        return run.then((result) => Response.json(result));
      },
    };
  }
}
