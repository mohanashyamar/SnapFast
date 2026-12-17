'use strict';

class MemDoc {
  constructor(db, path) {
    this.db = db;
    this.path = path;
    this.id = path.split('/').pop();
  }

  collection(name) {
    return new MemCol(this.db, `${this.path}/${name}`);
  }

  async get() {
    this.db.reads.push(this.path);
    const data = this.db.docs.get(this.path);
    return { exists: data !== undefined, id: this.id, data: () => (data === undefined ? undefined : { ...data }), ref: this };
  }

  async set(data, options) {
    this.db.writes.push(this.path);
    if (options && options.merge && this.db.docs.has(this.path)) {
      this.db.docs.set(this.path, { ...this.db.docs.get(this.path), ...data });
    } else {
      this.db.docs.set(this.path, { ...data });
    }
  }

  async delete() {
    this.db.writes.push(`delete:${this.path}`);
    this.db.docs.delete(this.path);
  }
}

class MemCol {
  constructor(db, path) {
    this.db = db;
    this.path = path;
    this._filters = [];
    this._limit = Infinity;
  }

  doc(id) {
    return new MemDoc(this.db, `${this.path}/${id}`);
  }

  where(field, op, value) {
    this._filters.push({ field, op, value });
    return this;
  }

  limit(n) {
    this._limit = n;
    return this;
  }

  async get() {
    this.db.reads.push(this.path);
    const prefix = `${this.path}/`;
    const docs = [];
    for (const [path, data] of this.db.docs) {
      if (!path.startsWith(prefix)) continue;
      const rest = path.slice(prefix.length);
      if (rest.includes('/')) continue;
      const ok = this._filters.every((filter) => filter.op === '==' && data[filter.field] === filter.value);
      if (!ok) continue;
      docs.push({ id: rest, data: () => ({ ...data }), ref: new MemDoc(this.db, path) });
      if (docs.length >= this._limit) break;
    }
    return { docs, empty: docs.length === 0, size: docs.length };
  }
}

class MemGroup {
  constructor(db, name) {
    this.db = db;
    this.name = name;
    this._filters = [];
  }

  where(field, op, value) {
    this._filters.push({ field, op, value });
    return this;
  }

  async get() {
    const docs = [];
    for (const [path, data] of this.db.docs) {
      const parts = path.split('/');
      if (parts.length < 2 || parts[parts.length - 2] !== this.name) continue;
      const ok = this._filters.every((filter) => filter.op === '==' && data[filter.field] === filter.value);
      if (!ok) continue;
      docs.push({ id: parts[parts.length - 1], data: () => ({ ...data }), ref: new MemDoc(this.db, path) });
    }
    return { docs, empty: docs.length === 0, size: docs.length };
  }
}

class MemDb {
  constructor() {
    this.docs = new Map();
    this.reads = [];
    this.writes = [];
    this._tx = Promise.resolve();
  }

  collection(name) {
    return new MemCol(this, name);
  }

  collectionGroup(name) {
    return new MemGroup(this, name);
  }

  async recursiveDelete(ref) {
    const prefix = `${ref.path}/`;
    for (const key of [...this.docs.keys()]) {
      if (key === ref.path || key.startsWith(prefix)) this.docs.delete(key);
    }
  }

  async runTransaction(fn) {
    const run = this._tx.then(() => fn({
      get: (ref) => ref.get(),
      set: (ref, data, options) => ref.set(data, options),
      delete: (ref) => ref.delete(),
    }));
    this._tx = run.then(() => {}, () => {});
    return run;
  }
}

function requestFor(uid, data, extra = {}) {
  const now = extra.now || Date.now();
  return {
    auth: {
      uid,
      token: {
        exp: extra.exp === undefined ? Math.floor(now / 1000) + 3600 : extra.exp,
        auth_time: extra.authTime === undefined ? Math.floor(now / 1000) : extra.authTime,
        firebase: { sign_in_provider: extra.provider || 'password' },
      },
    },
    app: extra.app === undefined ? { appId: 'snapfast' } : extra.app,
    data: data || {},
  };
}

module.exports = { MemDb, requestFor };
