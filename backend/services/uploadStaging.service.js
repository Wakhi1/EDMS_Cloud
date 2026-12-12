/**
 * services/uploadStaging.service.js
 * Resumable chunked uploads. The app opens an upload session, sends the
 * file in numbered chunks (each retried on its own if the network drops),
 * asks which chunks arrived to resume after a failure, then completes the
 * session. Registration endpoints (POST /api/documents, OCR preview,
 * checklist uploads) take the session id instead of a multipart file, so
 * a big file crosses the network once.
 *
 * Chunks are kept on the server's disk under UPLOAD_STAGING_DIR (default
 * backend/storage/upload-staging/<session id>/) — plaintext, like multer's
 * in-memory buffer, but only until the file is registered or the session
 * expires (24 h); the cleanup job removes both.
 */
const fs = require('fs');
const fsp = require('fs/promises');
const path = require('path');
const crypto = require('crypto');

const { pool } = require('../config/db');
const logger = require('../config/logger');
const { getSettingInt } = require('./settings.service');
const { resolveMimeType } = require('../utils/mimeType');

const STAGING_DIR = process.env.UPLOAD_STAGING_DIR || path.join(__dirname, '..', 'storage', 'upload-staging');
const MIN_CHUNK = 256 * 1024;
const MAX_CHUNK = 16 * 1024 * 1024;
const DEFAULT_CHUNK = 2 * 1024 * 1024;
const TTL_HOURS = 24;

class UploadError extends Error {
  constructor(message, status = 400) {
    super(message);
    this.status = status;
  }
}

const dirOf = (id) => path.join(STAGING_DIR, id);
const chunkPath = (id, index) => path.join(dirOf(id), `${index}.part`);
const assembledPath = (id) => path.join(dirOf(id), 'file');
const validId = (id) => /^[a-f0-9]{32}$/.test(String(id || ''));

async function maxBytes() {
  return (await getSettingInt('upload_max_mb', 500)) * 1024 * 1024;
}

async function receivedChunks(id) {
  try {
    const names = await fsp.readdir(dirOf(id));
    return names.filter((n) => n.endsWith('.part')).map((n) => Number(n.slice(0, -5))).filter(Number.isInteger).sort((a, b) => a - b);
  } catch {
    return [];
  }
}

/** The user's own session (company + user scoped), or an UploadError. */
async function getSession(user, id) {
  if (!validId(id)) throw new UploadError('Unknown upload', 404);
  const [[s]] = await pool.query('SELECT * FROM upload_sessions WHERE id = ? AND company_id = ? AND user_id = ?', [id, user.companyId, user.id]);
  if (!s) throw new UploadError('Unknown or expired upload — start it again', 404);
  return s;
}

async function describe(s) {
  return {
    id: s.id,
    fileName: s.file_name,
    mimeType: s.mime_type,
    size: Number(s.size_bytes),
    chunkSize: s.chunk_size,
    totalChunks: s.total_chunks,
    status: s.status,
    received: s.status === 'open' ? await receivedChunks(s.id) : [...Array(s.total_chunks).keys()],
    expiresAt: s.expires_at,
  };
}

async function createSession(user, { fileName, mimeType, size, sha256, chunkSize }) {
  const bytes = Number(size);
  if (!Number.isFinite(bytes) || bytes <= 0) throw new UploadError('The file is empty');
  const limit = await maxBytes();
  if (bytes > limit) throw new UploadError(`The file is larger than the ${Math.round(limit / 1048576)} MB upload limit`, 413);
  const name = path.basename(String(fileName || 'file')).slice(0, 255);
  const chunk = Math.min(MAX_CHUNK, Math.max(MIN_CHUNK, Number(chunkSize) || DEFAULT_CHUNK));
  const id = crypto.randomBytes(16).toString('hex');
  const total = Math.max(1, Math.ceil(bytes / chunk));
  await fsp.mkdir(dirOf(id), { recursive: true });
  await pool.query(
    `INSERT INTO upload_sessions (id, company_id, user_id, file_name, mime_type, size_bytes, chunk_size, total_chunks, sha256, expires_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NOW() + INTERVAL ${TTL_HOURS} HOUR)`,
    [id, user.companyId, user.id, name, resolveMimeType(name, mimeType || 'application/octet-stream'), bytes, chunk, total,
      /^[a-f0-9]{64}$/i.test(String(sha256 || '')) ? String(sha256).toLowerCase() : null]
  );
  return describe(await getSession(user, id));
}

/** Stores one chunk (idempotent: re-sending a chunk replaces it). */
async function putChunk(user, id, index, buffer) {
  const s = await getSession(user, id);
  if (s.status !== 'open') throw new UploadError('This upload is already complete', 409);
  const i = Number(index);
  if (!Number.isInteger(i) || i < 0 || i >= s.total_chunks) throw new UploadError('Chunk number out of range');
  const expected = i === s.total_chunks - 1 ? Number(s.size_bytes) - s.chunk_size * (s.total_chunks - 1) : s.chunk_size;
  if (!buffer || buffer.length !== expected) throw new UploadError(`Chunk ${i} should be ${expected} bytes, got ${buffer ? buffer.length : 0}`);
  await fsp.mkdir(dirOf(id), { recursive: true });
  const tmp = `${chunkPath(id, i)}.${process.pid}.tmp`;
  await fsp.writeFile(tmp, buffer);
  await fsp.rename(tmp, chunkPath(id, i));
  await pool.query('UPDATE upload_sessions SET expires_at = NOW() + INTERVAL ? HOUR WHERE id = ?', [TTL_HOURS, id]);
  return { index: i, received: (await receivedChunks(id)).length, totalChunks: s.total_chunks };
}

/** Joins the chunks into one file once all have arrived, checking size (and checksum when given). */
async function complete(user, id) {
  const s = await getSession(user, id);
  if (s.status !== 'open') return describe(s);
  const have = await receivedChunks(id);
  const missing = [];
  for (let i = 0; i < s.total_chunks; i += 1) if (!have.includes(i)) missing.push(i);
  if (missing.length) throw new UploadError(`${missing.length} chunk(s) still missing`, 409);

  const out = fs.createWriteStream(assembledPath(id));
  const hash = crypto.createHash('sha256');
  for (let i = 0; i < s.total_chunks; i += 1) {
    // eslint-disable-next-line no-await-in-loop
    const part = await fsp.readFile(chunkPath(id, i));
    hash.update(part);
    if (!out.write(part)) {
      // eslint-disable-next-line no-await-in-loop
      await new Promise((r) => { out.once('drain', r); });
    }
  }
  await new Promise((resolve, reject) => { out.end(resolve); out.on('error', reject); });
  const stat = await fsp.stat(assembledPath(id));
  if (stat.size !== Number(s.size_bytes)) throw new UploadError('The joined file has the wrong size — upload it again', 422);
  const digest = hash.digest('hex');
  if (s.sha256 && s.sha256 !== digest) {
    await fsp.rm(assembledPath(id), { force: true });
    throw new UploadError('The uploaded file is corrupt (checksum mismatch) — upload it again', 422);
  }
  for (let i = 0; i < s.total_chunks; i += 1) await fsp.rm(chunkPath(id, i), { force: true }); // eslint-disable-line no-await-in-loop
  await pool.query("UPDATE upload_sessions SET status = 'complete', sha256 = ? WHERE id = ?", [digest, id]);
  return describe({ ...s, status: 'complete' });
}

/**
 * The completed file as a multer-like object ({ buffer, originalname,
 * mimetype, size }) for the registration code paths.
 */
async function takeFile(user, id) {
  const s = await getSession(user, id);
  if (s.status === 'consumed') throw new UploadError('This upload was already registered', 409);
  if (s.status !== 'complete') throw new UploadError('This upload is not complete yet', 409);
  const buffer = await fsp.readFile(assembledPath(id));
  return { buffer, originalname: s.file_name, mimetype: s.mime_type, size: buffer.length, uploadId: id };
}

/** Marks a session used and removes its file. */
async function consume(id, documentId) {
  await pool.query("UPDATE upload_sessions SET status = 'consumed', document_id = ? WHERE id = ?", [documentId || null, id]);
  await fsp.rm(dirOf(id), { recursive: true, force: true }).catch(() => {});
}

async function abort(user, id) {
  const s = await getSession(user, id);
  await pool.query('DELETE FROM upload_sessions WHERE id = ?', [s.id]);
  await fsp.rm(dirOf(s.id), { recursive: true, force: true }).catch(() => {});
}

async function cleanup() {
  const [rows] = await pool.query("SELECT id FROM upload_sessions WHERE expires_at < NOW() OR (status = 'consumed' AND updated_at < NOW() - INTERVAL 1 DAY)");
  for (const r of rows) {
    // eslint-disable-next-line no-await-in-loop
    await fsp.rm(dirOf(r.id), { recursive: true, force: true }).catch(() => {});
  }
  if (rows.length) await pool.query('DELETE FROM upload_sessions WHERE id IN (?)', [rows.map((r) => r.id)]);
  // Folders left behind with no session row (e.g. after a database restore).
  try {
    const names = await fsp.readdir(STAGING_DIR);
    const ids = names.filter(validId);
    if (ids.length) {
      const [known] = await pool.query('SELECT id FROM upload_sessions WHERE id IN (?)', [ids]);
      const keep = new Set(known.map((k) => k.id));
      for (const id of ids) {
        if (keep.has(id)) continue; // eslint-disable-line no-continue
        // eslint-disable-next-line no-await-in-loop
        const stat = await fsp.stat(dirOf(id)).catch(() => null);
        // eslint-disable-next-line no-await-in-loop
        if (stat && Date.now() - stat.mtimeMs > TTL_HOURS * 3600 * 1000) await fsp.rm(dirOf(id), { recursive: true, force: true }).catch(() => {});
      }
    }
  } catch { /* staging dir not created yet */ }
}

async function startUploadCleanup() {
  await fsp.mkdir(STAGING_DIR, { recursive: true });
  const run = () => cleanup().catch((err) => logger.warn('Upload staging cleanup failed', { error: err.message }));
  await run();
  setInterval(run, 60 * 60 * 1000).unref();
}

/**
 * Express helper for registration routes: the multipart file if one was
 * sent, otherwise the completed upload named by body.uploadId; null if neither.
 */
async function fileFromRequest(req) {
  if (req.file) return req.file;
  if (req.body && req.body.uploadId) return takeFile(req.user, req.body.uploadId);
  return null;
}


module.exports = {
  UploadError, createSession, getSession, describe, putChunk, complete, takeFile, consume, abort,
  startUploadCleanup, fileFromRequest, MAX_CHUNK,
};
