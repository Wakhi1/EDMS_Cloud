/**
 * services/cache.service.js
 * Small in-process TTL cache for hot, read-mostly data (permission
 * lookups, feature flags, dashboard aggregates, reference lists).
 *
 * - cached(key, ttlMs, loader): returns the cached value or loads it once —
 *   concurrent callers for the same key share one in-flight load.
 * - invalidate(prefix): drops every key starting with prefix; call it from
 *   the routes that change the underlying data.
 *
 * Per process: in cluster mode (API_WORKERS > 1) each worker has its own
 * cache, so TTLs stay short (seconds) — a change made through one worker is
 * visible everywhere within the TTL, and immediately in the worker that
 * made it.
 */
const store = new Map(); // key -> { value, expires }
const inflight = new Map(); // key -> Promise
const MAX_ENTRIES = 5000;

async function cached(key, ttlMs, loader) {
  const hit = store.get(key);
  if (hit && hit.expires > Date.now()) return hit.value;
  if (inflight.has(key)) return inflight.get(key);
  const p = (async () => {
    try {
      const value = await loader();
      if (store.size >= MAX_ENTRIES) store.delete(store.keys().next().value);
      store.set(key, { value, expires: Date.now() + ttlMs });
      return value;
    } finally {
      inflight.delete(key);
    }
  })();
  inflight.set(key, p);
  return p;
}

function invalidate(prefix = '') {
  for (const key of store.keys()) {
    if (key.startsWith(prefix)) store.delete(key);
  }
}

function stats() {
  return { entries: store.size, inflight: inflight.size };
}

module.exports = { cached, invalidate, stats };
