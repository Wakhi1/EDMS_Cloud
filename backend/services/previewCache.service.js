/**
 * services/previewCache.service.js
 * Makes opening a record fast. Serving a file means fetching the ciphertext
 * from its storage provider, decrypting, verifying the checksum and (for
 * PDFs) stamping the watermark — on a big scan that can take longer than a
 * client will wait for the first byte. This keeps the prepared bytes of
 * recently opened versions in memory for a few minutes, and lets the
 * metadata request (GET /api/documents/:id, which the viewer makes first)
 * start preparing the file so it is ready, or nearly, when the content
 * request arrives. Concurrent requests for the same file share one
 * preparation.
 *
 * Memory only (never written to disk), bounded by PREVIEW_CACHE_MB
 * (default 256) and PREVIEW_CACHE_TTL_SECONDS (default 600). Permission
 * checks and audit stay in the routes: this only prepares bytes.
 */
const { getSettingBool, getSettingInt } = require('./settings.service');
const { loadVersionPlaintext } = require('./document.service');
const { watermarkPdf } = require('./watermark.service');
const logger = require('../config/logger');

const MAX_BYTES = (Number(process.env.PREVIEW_CACHE_MB) || 256) * 1024 * 1024;
const TTL_MS = (Number(process.env.PREVIEW_CACHE_TTL_SECONDS) || 600) * 1000;

const cache = new Map(); // key -> { buffer, expires }   (Map order = least recently used first)
const inflight = new Map(); // key -> Promise<Buffer>
let used = 0;

async function watermarkKey(row) {
  const on = row.mime_type === 'application/pdf'
    && (row.watermark_mode === 'on' || (row.watermark_mode === 'inherit' && await getSettingBool('watermark_downloads', true)));
  if (!on) return null;
  return `wm${await getSettingInt('active_watermark_template_id', 0)}`;
}

function evict() {
  const now = Date.now();
  for (const [key, entry] of cache) {
    if (used <= MAX_BYTES && entry.expires > now) break;
    cache.delete(key);
    used -= entry.buffer.length;
  }
}

function remember(key, buffer) {
  if (buffer.length > MAX_BYTES / 2) return; // too big to be worth holding
  const old = cache.get(key);
  if (old) used -= old.buffer.length;
  cache.delete(key);
  cache.set(key, { buffer, expires: Date.now() + TTL_MS });
  used += buffer.length;
  evict();
}

/**
 * The bytes to serve for [row] (needs version_id, mime_type, watermark_mode)
 * — from the cache, a preparation already running, or prepared now.
 * Throws document.service's IntegrityError when the stored file is corrupt.
 */
async function prepare(row) {
  const wm = await watermarkKey(row);
  const key = `${row.version_id}:${wm || 'plain'}`;
  const hit = cache.get(key);
  if (hit && hit.expires > Date.now()) {
    cache.delete(key);
    cache.set(key, hit); // most recently used
    return hit.buffer;
  }
  if (inflight.has(key)) return inflight.get(key);
  const job = (async () => {
    const file = await loadVersionPlaintext(row.version_id);
    if (!file) throw new Error('Content not found');
    const buffer = wm ? await watermarkPdf(file.buffer) : file.buffer;
    remember(key, buffer);
    return buffer;
  })();
  inflight.set(key, job);
  try {
    return await job;
  } finally {
    inflight.delete(key);
  }
}

/** Starts preparing in the background (from the metadata request); errors are logged, never thrown. */
function warm(row) {
  if (!row || !row.version_id) return;
  prepare(row).catch((err) => logger.warn('Preview warm-up failed', { versionId: row.version_id, error: err.message }));
}

function stats() {
  return { entries: cache.size, bytes: used, maxBytes: MAX_BYTES, inflight: inflight.size };
}

module.exports = { prepare, warm, stats };
