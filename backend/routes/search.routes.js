/**
 * routes/search.routes.js
 * GET /api/search/quick?q= — the header search's live suggestions: the best
 * few matching records and folders while the user types. Deliberately small
 * and fast (8 records, 5 folders); the full Search screen
 * (documents.routes.js GET /) is still where Enter takes you.
 *
 * Matches as you type, unlike a plain natural-language MATCH: record and
 * member numbers by prefix, titles and member names by substring, and
 * titles/OCR text by word prefix ("pay" finds "payment"). Results are
 * ranked so an exact record number comes first, then prefixes, then
 * title hits, then content hits.
 *
 * RBAC: needs the 'repository' module (otherwise empty results with
 * access.records = false), scoped to the caller's company, and only
 * records/folders the caller's ACLs allow.
 */
const express = require('express');
const { pool } = require('../config/db');
const { ok } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const aclService = require('../services/acl.service');
const { viewableModules, docScope } = require('../services/insights.service');

const router = express.Router();
router.use(authenticate);

const RECORD_LIMIT = 8;
const FOLDER_LIMIT = 5;

/** "pension claim" -> "+pension* +claim*", stripping boolean-mode operators from user input. */
function booleanPrefixQuery(q) {
  return q
    .split(/\s+/)
    .map((w) => w.replace(/[^\p{L}\p{N}_]/gu, ''))
    .filter((w) => w.length >= 2)
    .map((w) => `+${w}*`)
    .join(' ');
}

const escapeLike = (s) => s.replace(/[\\%_]/g, (c) => `\\${c}`);

router.get('/quick', asyncHandler(async (req, res) => {
  const q = String(req.query.q || '').trim().slice(0, 100);
  const modules = await viewableModules(req.user);
  const canRecords = modules === null || modules.has('repository');
  if (q.length < 2 || !canRecords) return ok(res, { q, records: [], folders: [], access: { records: canRecords } });

  const accessible = await aclService.accessibleDocumentIds(req.user);
  const scope = docScope(req.user, accessible);
  const like = `%${escapeLike(q)}%`;
  const prefix = `${escapeLike(q)}%`;
  const words = booleanPrefixQuery(q);
  const fulltext = words
    ? 'OR MATCH(d.title) AGAINST (? IN BOOLEAN MODE) OR MATCH(v.ocr_text) AGAINST (? IN BOOLEAN MODE)'
    : '';

  const [records] = await pool.query(
    `SELECT d.id, d.record_no AS recordNo, d.title, d.status, d.member_number AS memberNumber, d.member_name AS memberName,
            dt.name AS documentType, f.path AS folderPath, d.updated_at AS updatedAt,
            CASE
              WHEN d.record_no = ? THEN 0
              WHEN d.record_no LIKE ? THEN 1
              WHEN d.member_number LIKE ? THEN 2
              WHEN d.title LIKE ? THEN 3
              WHEN d.title LIKE ? OR d.member_name LIKE ? THEN 4
              ELSE 5
            END AS rank_,
            CASE
              WHEN d.record_no LIKE ? THEN 'record number'
              WHEN d.member_number LIKE ? THEN 'member number'
              WHEN d.member_name LIKE ? THEN 'member name'
              WHEN d.title LIKE ? ${words ? 'OR MATCH(d.title) AGAINST (? IN BOOLEAN MODE)' : ''} THEN 'title'
              ELSE 'content'
            END AS matchedOn
     FROM documents d
     JOIN document_types dt ON dt.id = d.document_type_id
     JOIN folders f ON f.id = d.folder_id
     LEFT JOIN document_versions v ON v.id = d.current_version_id
     WHERE ${scope.sql} AND d.status <> 'archived' AND (v.file_name IS NULL OR v.file_name NOT LIKE '.%')
       AND (d.record_no LIKE ? OR d.member_number LIKE ? OR d.title LIKE ? OR d.member_name LIKE ? ${fulltext})
     ORDER BY rank_, d.updated_at DESC
     LIMIT ${RECORD_LIMIT}`,
    [
      q, prefix, prefix, prefix, like, like,
      prefix, prefix, like, like, ...(words ? [words] : []),
      ...scope.params,
      prefix, prefix, like, like, ...(words ? [words, words] : []),
    ]
  );

  const [folderRows] = await pool.query(
    `SELECT f.id, f.name, f.path,
            (SELECT COUNT(*) FROM documents d WHERE d.folder_id = f.id AND d.status NOT IN ('archived','disposed')) AS documents
     FROM folders f WHERE f.company_id = ? AND f.name LIKE ?
     ORDER BY (f.name LIKE ?) DESC, CHAR_LENGTH(f.path) LIMIT ${FOLDER_LIMIT * 3}`,
    [req.user.companyId, like, prefix]
  );
  const folders = (await aclService.filterAccessible(req.user.id, req.user.role, 'folder', folderRows)).slice(0, FOLDER_LIMIT);

  return ok(res, {
    q,
    records: records.map(({ rank_, ...r }) => r),
    folders: folders.map((f) => ({ ...f, documents: Number(f.documents) })),
    access: { records: true },
  });
}));

module.exports = router;
