/**
 * services/recordIndex.service.js
 * Admin-issued "record indexes" (record_indexes table) — the pool every
 * upload path now claims a record_no from, instead of inventing/free-typing
 * one. Claiming is a simple atomic compare-and-set (`UPDATE ... WHERE
 * status='available'`), not a SELECT...FOR UPDATE/transaction — consistent
 * with this codebase's existing lightweight-concurrency style (e.g. the
 * retry-on-duplicate loops this replaces in batch.service.js/import.service.js).
 *
 * Lifecycle: claim (flips 'available' -> 'used', reserving the slot) happens
 * BEFORE the caller's own document insert, since registerDocument/import's
 * own transaction has no knowledge of this table. If that insert then fails,
 * the caller must call releaseIndex() to give the slot back — callers own
 * that responsibility, this service does not swallow their errors.
 */
const { pool } = require('../config/db');

class NoAvailableIndexError extends Error {
  constructor(typeName) {
    super(`No available record index for "${typeName}" — ask an admin to add more in Settings → Indexing.`);
    this.code = 'NO_AVAILABLE_INDEX';
  }
}

class IndexUnavailableError extends Error {
  constructor() {
    super('That record index is no longer available — pick another.');
    this.code = 'INDEX_UNAVAILABLE';
  }
}

/** Largest number already used after `prefix` (in record_indexes and documents.record_no). */
async function highestNumber(prefix) {
  const sql = (table, col) => `SELECT MAX(CAST(SUBSTRING(${col}, ?) AS UNSIGNED)) AS n FROM ${table}
     WHERE ${col} LIKE ? AND SUBSTRING(${col}, ?) REGEXP '^[0-9]+$'`;
  const like = `${prefix.replace(/[\\%_]/g, (c) => `\\${c}`)}%`;
  const from = prefix.length + 1;
  const [[a]] = await pool.query(sql('record_indexes', 'index_value'), [from, like, from]);
  const [[b]] = await pool.query(sql('documents', 'record_no'), [from, like, from]);
  return Math.max(Number(a.n) || 0, Number(b.n) || 0);
}

/**
 * Produces `count` new "TYPECODE-YEAR-NNNN" values, numbered on from the
 * highest one already used this year for the type (record_indexes and legacy
 * documents.record_no) — so there is no practical limit and no collisions.
 * Numbers have at least 4 digits and grow (10000, 10001, …) when needed.
 */
async function generateIndexValues(typeCode, count) {
  const year = new Date().getFullYear();
  const prefix = `${typeCode}-${year}-`;
  let next = (await highestNumber(prefix)) + 1;
  const values = [];
  while (values.length < count) {
    const batch = [];
    for (let i = 0; i < count - values.length; i += 1) {
      batch.push(`${prefix}${String(next).padStart(4, '0')}`);
      next += 1;
    }
    // Belt and braces: skip any value that exists in another form.
    // eslint-disable-next-line no-await-in-loop
    const [taken] = await pool.query(
      'SELECT index_value AS v FROM record_indexes WHERE index_value IN (?) UNION SELECT record_no FROM documents WHERE record_no IN (?)',
      [batch, batch]
    );
    const used = new Set(taken.map((t) => t.v));
    values.push(...batch.filter((v) => !used.has(v)));
  }
  return values;
}

/** Claims one specific index row by id. Throws IndexUnavailableError if it's not there/available/matching. */
async function claimSpecificIndex({ recordIndexId, documentTypeId, companyId }) {
  const [result] = await pool.query(
    `UPDATE record_indexes SET status = 'used' WHERE id = ? AND company_id = ? AND document_type_id = ? AND status = 'available'`,
    [recordIndexId, companyId, documentTypeId]
  );
  if (result.affectedRows !== 1) throw new IndexUnavailableError();

  const [[row]] = await pool.query('SELECT id, index_value AS indexValue FROM record_indexes WHERE id = ?', [recordIndexId]);
  return row;
}

/**
 * When the Indexing module is turned off nobody manages the pool, so it
 * refills itself: makes sure at least `min` available numbers exist for the
 * type (sequential, same format as generated ones). No-op while Indexing is on.
 */
async function topUpWhenUnmanaged({ companyId, documentTypeId, userId, min = 10 }) {
  // Required lazily: access.service is a sibling with its own pool use.
  const access = require('./access.service'); // eslint-disable-line global-require
  if (await access.isModuleEnabled(companyId, 'indexing')) return 0;
  const [[{ n }]] = await pool.query(
    `SELECT COUNT(*) AS n FROM record_indexes WHERE company_id = ? AND document_type_id = ? AND status = 'available'`,
    [companyId, documentTypeId]
  );
  if (Number(n) >= min) return 0;
  const [[type]] = await pool.query('SELECT code FROM document_types WHERE id = ? AND company_id = ?', [documentTypeId, companyId]);
  if (!type) return 0;
  let owner = userId;
  if (!owner) {
    const [[u]] = await pool.query('SELECT id FROM users WHERE company_id = ? ORDER BY id LIMIT 1', [companyId]);
    owner = u?.id;
  }
  if (!owner) return 0;
  const values = await generateIndexValues(type.code, min - Number(n));
  await pool.query(
    'INSERT IGNORE INTO record_indexes (company_id, document_type_id, index_value, created_by) VALUES ?',
    [values.map((v) => [companyId, documentTypeId, v, owner])]
  );
  return values.length;
}

/** Claims the oldest available index for a type — for unattended paths (Capture & Scan batch, Import) with no human picker. */
async function claimNextAvailable({ documentTypeId, companyId, userId }) {
  await topUpWhenUnmanaged({ companyId, documentTypeId, userId, min: 1 });
  for (let attempt = 0; attempt < 5; attempt += 1) {
    // eslint-disable-next-line no-await-in-loop
    const [[candidate]] = await pool.query(
      `SELECT id FROM record_indexes WHERE company_id = ? AND document_type_id = ? AND status = 'available' ORDER BY id LIMIT 1`,
      [companyId, documentTypeId]
    );
    if (!candidate) {
      // eslint-disable-next-line no-await-in-loop
      const [[type]] = await pool.query('SELECT name FROM document_types WHERE id = ?', [documentTypeId]);
      throw new NoAvailableIndexError(type ? type.name : `type #${documentTypeId}`);
    }
    try {
      // eslint-disable-next-line no-await-in-loop
      return await claimSpecificIndex({ recordIndexId: candidate.id, documentTypeId, companyId });
    } catch (err) {
      if (err instanceof IndexUnavailableError) continue; // eslint-disable-line no-continue -- lost a race, try the next one
      throw err;
    }
  }
  throw new IndexUnavailableError();
}

/** Gives a claimed index back to the pool — call from a catch block whenever the downstream document write fails after claiming. */
async function releaseIndex(recordIndexId) {
  if (!recordIndexId) return;
  await pool.query(
    `UPDATE record_indexes SET status = 'available', used_by_document_id = NULL, used_at = NULL WHERE id = ?`,
    [recordIndexId]
  );
}

/** Links a claimed index to the document it ended up on, once that document's row actually exists. */
async function linkIndexToDocument(recordIndexId, documentId) {
  await pool.query(
    `UPDATE record_indexes SET used_by_document_id = ?, used_at = NOW() WHERE id = ?`,
    [documentId, recordIndexId]
  );
}

module.exports = {
  topUpWhenUnmanaged,
  NoAvailableIndexError,
  IndexUnavailableError,
  generateIndexValues,
  claimSpecificIndex,
  claimNextAvailable,
  releaseIndex,
  linkIndexToDocument,
};
