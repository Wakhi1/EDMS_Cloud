/**
 * services/license/licenseStore.js
 * Persists the license state (licenseState.js) so it survives restarts and
 * can't simply be edited:
 *
 *  - The state is encrypted and authenticated (AES-256-GCM) with a key
 *    derived from MASTER_KEK_BASE64 (HKDF, purpose-bound). A hand-edited
 *    or swapped blob fails to decrypt and is treated as tampered.
 *  - It lives in its own table, `license_state` (one row).
 *  - The latest clock reading is also kept in a second encrypted file next
 *    to the document store, and the larger of the two wins on load — so
 *    restoring an old database row doesn't rewind the clock history.
 *
 * Writes are cheap but not free, so callers persist clock readings at most
 * once a minute (see license.service.js).
 */
const fs = require('fs/promises');
const path = require('path');
const crypto = require('crypto');
const { pool } = require('../../config/db');
const logger = require('../../config/logger');

const PURPOSE = 'edms-license-state-v1';
let ensured = false;

function key() {
  const b64 = process.env.MASTER_KEK_BASE64;
  const master = b64 ? Buffer.from(b64, 'base64') : null;
  if (!master || master.length !== 32) throw new Error('MASTER_KEK_BASE64 must be set (32 bytes, base64) to store the license.');
  return Buffer.from(crypto.hkdfSync('sha256', master, Buffer.alloc(0), Buffer.from(PURPOSE), 32));
}

function seal(obj) {
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv('aes-256-gcm', key(), iv);
  cipher.setAAD(Buffer.from(PURPOSE));
  const enc = Buffer.concat([cipher.update(JSON.stringify(obj), 'utf8'), cipher.final()]);
  return `v1.${Buffer.concat([iv, cipher.getAuthTag(), enc]).toString('base64')}`;
}

function open(blob) {
  if (typeof blob !== 'string' || !blob.startsWith('v1.')) throw new Error('unknown format');
  const raw = Buffer.from(blob.slice(3), 'base64');
  const decipher = crypto.createDecipheriv('aes-256-gcm', key(), raw.subarray(0, 12));
  decipher.setAAD(Buffer.from(PURPOSE));
  decipher.setAuthTag(raw.subarray(12, 28));
  return JSON.parse(Buffer.concat([decipher.update(raw.subarray(28)), decipher.final()]).toString('utf8'));
}

function clockFile() {
  return path.join(path.resolve(process.env.LOCAL_STORAGE_PATH || './storage'), '.license-clock');
}

async function ensureTable() {
  if (ensured) return;
  await pool.query(
    `CREATE TABLE IF NOT EXISTS license_state (
       id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
       payload MEDIUMTEXT NOT NULL,
       updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
     ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4`
  );
  ensured = true;
}

async function readClockFile() {
  try {
    return open((await fs.readFile(clockFile(), 'utf8')).trim()).lastSeenAt || 0;
  } catch {
    return 0;
  }
}

/**
 * Returns { state, tampered }. state is null when nothing is stored (or it
 * can't be trusted). tampered is true when a stored blob failed to decrypt.
 */
async function load() {
  await ensureTable();
  const [[row]] = await pool.query('SELECT payload FROM license_state WHERE id = 1');
  const fileSeen = await readClockFile();
  if (!row) return { state: null, tampered: false, fileSeenAt: fileSeen };
  try {
    const state = open(row.payload);
    if (fileSeen > (state.lastSeenAt || 0)) state.lastSeenAt = fileSeen;
    return { state, tampered: false, fileSeenAt: fileSeen };
  } catch (err) {
    logger.error('Stored license state could not be decrypted — treating it as tampered', { error: err.message });
    return { state: null, tampered: true, fileSeenAt: fileSeen };
  }
}

async function save(state) {
  await ensureTable();
  const payload = seal(state);
  await pool.query(
    'INSERT INTO license_state (id, payload) VALUES (1, ?) ON DUPLICATE KEY UPDATE payload = VALUES(payload)',
    [payload]
  );
  try {
    await fs.mkdir(path.dirname(clockFile()), { recursive: true });
    await fs.writeFile(clockFile(), seal({ lastSeenAt: state.lastSeenAt || 0 }), 'utf8');
  } catch (err) {
    logger.warn('Could not write the license clock file', { error: err.message });
  }
}

module.exports = { load, save, seal, open, clockFile };
