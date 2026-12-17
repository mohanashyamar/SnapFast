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
  }

  doc(id) {
    return new MemDoc(this.db, `${this.path}/${id}`);
  }

  limit() {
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
      docs.push({ id: rest, data: () => ({ ...data }), ref: new MemDoc(this.db, path) });
    }
    return { docs, empty: docs.length === 0, size: docs.length };
  }
}

class MemDb {
  constructor() {
    this.docs = new Map();
    this.reads = [];
    this.writes = [];
  }

  collection(name) {
    return new MemCol(this, name);
  }

  async runTransaction(fn) {
    const tx = {
      get: (ref) => ref.get(),
      set: (ref, data, options) => ref.set(data, options),
      delete: (ref) => ref.delete(),
    };
    return fn(tx);
  }
}

function requestFor(uid, data, extra = {}) {
  const now = extra.now || Date.now();
  return {
    auth: { uid, token: { exp: extra.exp === undefined ? Math.floor(now / 1000) + 3600 : extra.exp } },
    app: extra.app === undefined ? { appId: 'snapfast' } : extra.app,
    data: data || {},
  };
}

module.exports = { MemDb, requestFor };
