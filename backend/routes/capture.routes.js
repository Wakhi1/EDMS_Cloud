/**
 * routes/capture.routes.js
 * Capture & Scan: batch list/detail/export, manual bulk upload (which
 * covers "manual" and "device" intake — a browser file picker on a mobile
 * device already opens the camera/gallery natively, so no separate device
 * API is needed), a retroactive manual stats-entry endpoint, and a narrow
 * read-only status view of the automated intake connectors. The actual
 * automated polling lives in services/capture/scheduler.js and
 * services/capture/batch.service.js; this file is the HTTP surface over
 * that plus the older manual-entry path.
 *
 * Route order matters: literal paths (/summary, /connector-status,
 * /export.csv, /upload) must be registered before /:id, same discipline as
 * integrations.routes.js and permissions.routes.js.
 */
const express = require('express');

const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { requireModuleAccess, requireHomeCompany } = require('../middleware/rbac.middleware');
const aclService = require('../services/acl.service');
const watchedFolder = require('../services/intake/watchedFolder.intake');
const { getIntegrationConfig } = require('../utils/integrationConfig');
const upload = require('../middleware/upload.middleware');
const { logAudit } = require('../services/audit.service');
const { getSettingInt } = require('../services/settings.service');
const { runBatch } = require('../services/capture/batch.service');
const { CONNECTORS: INTAKE_CONNECTORS, pollConnector, parseConfig } = require('../services/capture/scheduler');

const router = express.Router();
router.use(authenticate);

/** GET /api/capture-batches/summary — throughput per intake source, for the KPI dashboard. */
router.get('/summary', requireModuleAccess('capture'), asyncHandler(async (req, res) => {
  const [rows] = await pool.query(
    `SELECT source, COUNT(*) AS batches, SUM(pages) AS total_pages, SUM(documents) AS total_documents,
            ROUND(AVG(success_rate), 1) AS avg_success_rate
     FROM capture_batches WHERE company_id = ? GROUP BY source`,
    [req.user.companyId]
  );
  return ok(res, rows);
}));

/**
 * GET /api/capture-batches/connector-status — id/name/status/last_sync_at
 * only for the three automated intake connectors, deliberately narrower
 * than GET /api/integrations (admin-only, includes config_json) — same
 * pattern as integrations.routes.js's /storage-options. Lets a Records
 * Officer see "last run 2 min ago" without seeing connection credentials.
 */
router.get('/connector-status', requireModuleAccess('capture'), asyncHandler(async (req, res) => {
  const [rows] = await pool.query(
    `SELECT id, name, status, last_sync_at, config_json FROM integrations WHERE id IN (?) ORDER BY name`,
    [Object.keys(INTAKE_CONNECTORS)]
  );
  // Only non-secret facts from config_json: never host/user/password.
  return ok(res, rows.map(({ config_json: raw, ...r }) => {
    const config = parseConfig(raw);
    return {
      ...r,
      enabled: Boolean(config.enabled),
      destinationSet: Boolean(config.defaultFolderId || process.env.CAPTURE_DEFAULT_FOLDER_ID),
      pollEvery: config.pollIntervalSeconds ? `${config.pollIntervalSeconds} s` : `${config.pollIntervalMinutes || 15} min`,
    };
  }));
}));

/** GET /api/capture-batches/export.csv */
router.get('/export.csv', requireModuleAccess('capture'), asyncHandler(async (req, res) => {
  const limit = await getSettingInt('bulk_export_limit', 500);
  const [rows] = await pool.query(
    `SELECT b.id, b.batch_no, b.source, b.status, b.pages, b.documents, b.success_rate,
            b.started_at, b.completed_at, u.full_name AS created_by
     FROM capture_batches b LEFT JOIN users u ON u.id = b.created_by
     WHERE b.company_id = ?
     ORDER BY b.id DESC LIMIT ?`,
    [req.user.companyId, limit]
  );
  const header = 'id,batch_no,source,status,pages,documents,success_rate,started_at,completed_at,created_by\n';
  const csvEscape = (v) => (v === null || v === undefined ? '' : `"${String(v).replace(/"/g, '""')}"`);
  const body = rows.map((r) => Object.values(r).map(csvEscape).join(',')).join('\n');

  await logAudit({ userId: req.user.id, action: 'Download', recordType: 'capture_batch', recordId: 'export', ip: req.ip });

  res.setHeader('Content-Type', 'text/csv');
  res.setHeader('Content-Disposition', 'attachment; filename="capture-batches-export.csv"');
  return res.send(header + body);
}));

/**
 * POST /api/capture-batches/upload — multipart, multiple files. Manual or
 * device bulk upload: "batching of documents (uploading in bulk)". Each
 * file is auto-classified and registered through the same pipeline as
 * automated intake (services/capture/batch.service.js), synchronously —
 * fine for the small batches a human uploads in one sitting.
 */
router.post(
  '/upload',
  requireModuleAccess('capture', 'create'),
  upload.array('files', 50),
  asyncHandler(async (req, res) => {
    if (!req.files || req.files.length === 0) return fail(res, 'At least one file is required', 400);

    // network_scanner = scanned in the app (NAPS2 scan bridge) from Capture & Scan.
    const source = ['device_upload', 'network_scanner'].includes(req.body.source) ? req.body.source : 'manual_upload';
    const defaultFolderId = req.body.folderId ? Number(req.body.folderId) : undefined;
    const documentTypeId = req.body.documentTypeId ? Number(req.body.documentTypeId) : undefined;
    // Empty / 'all' = the records belong to all departments.
    const departmentId = req.body.departmentId && req.body.departmentId !== 'all' ? Number(req.body.departmentId) : undefined;
    if (departmentId) {
      const [[dept]] = await pool.query('SELECT id FROM departments WHERE id = ? AND company_id = ?', [departmentId, req.user.companyId]);
      if (!dept) return fail(res, 'Unknown department', 422);
    }

    let result;
    try {
      result = await runBatch({
        source,
        files: req.files.map((f) => ({ fileName: f.originalname, buffer: f.buffer, mimeType: f.mimetype })),
        defaultFolderId,
        documentTypeId,
        departmentId,
        createdBy: req.user.id,
        ip: req.ip,
      });
    } catch (err) {
      if (err.message === 'Invalid document type') return fail(res, err.message, 422);
      throw err;
    }
    const { items, ...summary } = result; // eslint-disable-line no-unused-vars
    return ok(res, summary, 'Batch uploaded', 201);
  })
);

/** GET /api/capture-batches?source=&status=&from=&to= — real batch rows (not just the aggregate summary). */
router.get('/', requireModuleAccess('capture'), asyncHandler(async (req, res) => {
  const { source, status, from, to } = req.query;
  const clauses = ['b.company_id = ?'];
  const params = [req.user.companyId];
  if (source) { clauses.push('b.source = ?'); params.push(source); }
  if (status) { clauses.push('b.status = ?'); params.push(status); }
  if (from) { clauses.push('b.created_at >= ?'); params.push(from); }
  if (to) { clauses.push('b.created_at <= ?'); params.push(to); }
  const where = clauses.length ? `WHERE ${clauses.join(' AND ')}` : '';

  const [rows] = await pool.query(
    `SELECT b.id, b.batch_no, b.source, b.status, b.pages, b.documents, b.success_rate,
            b.started_at, b.completed_at, b.created_at, u.full_name AS created_by
     FROM capture_batches b LEFT JOIN users u ON u.id = b.created_by
     ${where} ORDER BY b.created_at DESC LIMIT 200`,
    params
  );
  return ok(res, rows);
}));

/**
 * POST /api/capture-batches — retroactive manual stats-entry (e.g. logging
 * a scanning session that had no network integration, after the fact). No
 * file upload, no per-document linkage — kept alongside the real /upload
 * path for cases where there's genuinely nothing to upload.
 */
router.post('/', requireModuleAccess('capture', 'create'), asyncHandler(async (req, res) => {
  const { batchNo, source, pages, documents, successRate } = req.body;
  const [result] = await pool.query(
    `INSERT INTO capture_batches (company_id, batch_no, source, status, pages, documents, success_rate, created_by, started_at, completed_at)
     VALUES (?, ?, ?, 'completed', ?, ?, ?, ?, NOW(), NOW())`,
    [req.user.companyId, batchNo, source, pages || 0, documents || 0, successRate || 0, req.user.id]
  );
  await logAudit({ userId: req.user.id, action: 'Capture', recordType: 'capture_batch', recordId: result.insertId, detail: `${source}: ${documents} records (manual log)`, ip: req.ip });
  return ok(res, { id: result.insertId }, 'Batch recorded', 201);
}));

// ---------------------------------------------------------------------------
// Intake channels — the files each channel captured, and the watched
// folder's own server-side files. Registered before GET /:id below.
// ---------------------------------------------------------------------------

const SOURCES = ['watched_folder', 'ftp', 'email_intake', 'network_scanner', 'manual_upload', 'device_upload'];

/**
 * GET /api/capture-batches/items?source=&status=&q=&limit= — every file a
 * channel captured (newest first), with the record it became. Company
 * scoped; rows whose record the caller may not open are left out.
 * "uploads" as source means manual + device uploads together.
 */
router.get('/items', requireModuleAccess('capture'), asyncHandler(async (req, res) => {
  const { source, status, q } = req.query;
  const limit = Math.min(Number(req.query.limit) || 300, 1000);
  const clauses = ['i.company_id = ?'];
  const params = [req.user.companyId];
  if (source === 'uploads') clauses.push("b.source IN ('manual_upload','device_upload')");
  else if (source) {
    if (!SOURCES.includes(source)) return fail(res, 'Unknown source', 400);
    clauses.push('b.source = ?'); params.push(source);
  }
  if (status) { clauses.push('i.status = ?'); params.push(status); }
  if (q) {
    clauses.push('(i.source_file_name LIKE ? OR d.record_no LIKE ? OR d.title LIKE ?)');
    params.push(`%${q}%`, `%${q}%`, `%${q}%`);
  }
  const [rows] = await pool.query(
    `SELECT i.id, i.source_file_name AS fileName, i.status, i.error_message AS errorMessage, i.created_at AS capturedAt,
            b.id AS batchId, b.batch_no AS batchNo, b.source,
            d.id AS documentId, d.record_no AS recordNo, d.title, d.status AS documentStatus,
            f.path AS folderPath, v.mime_type AS mimeType, v.size_bytes AS sizeBytes, v.page_count AS pageCount,
            CHAR_LENGTH(v.ocr_text) AS textChars, rc.name AS retentionClass, d.retention_due_at AS retentionDueAt
     FROM capture_batch_items i
     JOIN capture_batches b ON b.id = i.batch_id
     LEFT JOIN documents d ON d.id = i.document_id
     LEFT JOIN folders f ON f.id = d.folder_id
     LEFT JOIN document_versions v ON v.id = d.current_version_id
     LEFT JOIN retention_classes rc ON rc.id = d.retention_class_id
     WHERE ${clauses.join(' AND ')}
     ORDER BY i.id DESC LIMIT ?`,
    [...params, limit]
  );
  const withDocs = rows.filter((r) => r.documentId);
  const visible = new Set((await aclService.filterAccessible(req.user.id, req.user.role, 'document', withDocs, 'documentId')).map((r) => r.id));
  return ok(res, rows.filter((r) => !r.documentId || visible.has(r.id)).map((r) => ({
    ...r,
    sizeBytes: r.sizeBytes === null ? null : Number(r.sizeBytes),
    textChars: r.textChars === null ? null : Number(r.textChars),
  })));
}));

/**
 * Removes capture log entries (and, when asked, sends the records they
 * filed to the recycle bin). Duplicate and failed entries never touch a
 * record: a duplicate points at the original record, which must stay.
 * Batch totals are recomputed; a batch left with no entries is removed.
 */
async function deleteCaptureItems(req, ids, withRecord) {
  const clean = [...new Set(ids.map(Number).filter((n) => Number.isInteger(n) && n > 0))].slice(0, 500);
  if (!clean.length) return { deleted: 0, archived: 0, skipped: [] };
  const [items] = await pool.query(
    `SELECT i.id, i.batch_id, i.status, i.document_id, i.source_file_name, d.record_no, d.status AS document_status
     FROM capture_batch_items i LEFT JOIN documents d ON d.id = i.document_id
     WHERE i.company_id = ? AND i.id IN (?)`,
    [req.user.companyId, clean]
  );
  let archived = 0;
  const skipped = [];
  const batches = new Set();
  for (const item of items) {
    if (withRecord && item.status === 'succeeded' && item.document_id && !['archived', 'disposed'].includes(item.document_status)) {
      // eslint-disable-next-line no-await-in-loop
      const caps = await aclService.effectiveCapabilities(req.user, item.document_id);
      if (!caps.includes('delete')) {
        skipped.push(item.record_no || item.source_file_name);
        continue; // keep the entry too, so the record stays traceable to its capture
      }
      // eslint-disable-next-line no-await-in-loop
      await pool.query(`UPDATE documents SET status = 'archived' WHERE id = ?`, [item.document_id]);
      // eslint-disable-next-line no-await-in-loop
      await logAudit({ userId: req.user.id, action: 'Delete', recordType: 'document', recordId: item.document_id, detail: `${item.record_no} archived from Capture & Scan`, ip: req.ip });
      archived += 1;
    }
    // eslint-disable-next-line no-await-in-loop
    await pool.query('DELETE FROM capture_batch_items WHERE id = ?', [item.id]);
    // eslint-disable-next-line no-await-in-loop
    await logAudit({ userId: req.user.id, action: 'Delete', recordType: 'capture_item', recordId: item.id, detail: `Removed capture entry ${item.source_file_name}${item.record_no ? ` (${item.record_no})` : ''}`, ip: req.ip });
    batches.add(item.batch_id);
  }
  for (const batchId of batches) {
    // eslint-disable-next-line no-await-in-loop
    const [[c]] = await pool.query(
      `SELECT COUNT(*) AS total, SUM(i.status = 'succeeded') AS succeeded, COALESCE(SUM(CASE WHEN i.status = 'succeeded' THEN v.page_count END), 0) AS pages
       FROM capture_batch_items i LEFT JOIN documents d ON d.id = i.document_id LEFT JOIN document_versions v ON v.id = d.current_version_id
       WHERE i.batch_id = ?`,
      [batchId]
    );
    const total = Number(c.total) || 0;
    const succeeded = Number(c.succeeded) || 0;
    if (total === 0) {
      // eslint-disable-next-line no-await-in-loop
      await pool.query('DELETE FROM capture_batches WHERE id = ? AND company_id = ?', [batchId, req.user.companyId]);
    } else {
      // eslint-disable-next-line no-await-in-loop
      await pool.query('UPDATE capture_batches SET documents = ?, pages = ?, success_rate = ? WHERE id = ?', [succeeded, Number(c.pages) || 0, ((succeeded / total) * 100).toFixed(2), batchId]);
    }
  }
  return { deleted: items.length - skipped.length, archived, skipped };
}

function deleteMessage(r) {
  const parts = [`${r.deleted} entr${r.deleted === 1 ? 'y' : 'ies'} removed`];
  if (r.archived) parts.push(`${r.archived} record${r.archived === 1 ? '' : 's'} moved to the recycle bin`);
  if (r.skipped.length) parts.push(`${r.skipped.length} skipped (no delete access)`);
  return parts.join(' · ');
}

/** POST /api/capture-batches/items/bulk-delete — { ids: [...], withRecord } */
router.post('/items/bulk-delete', requireModuleAccess('capture', 'delete'), asyncHandler(async (req, res) => {
  if (!Array.isArray(req.body?.ids) || !req.body.ids.length) return fail(res, 'Pick at least one entry', 400);
  const result = await deleteCaptureItems(req, req.body.ids, req.body.withRecord === true);
  return ok(res, result, deleteMessage(result));
}));

/** DELETE /api/capture-batches/items/:id?withRecord=1 — remove one capture entry. */
router.delete('/items/:id', requireModuleAccess('capture', 'delete'), asyncHandler(async (req, res) => {
  const result = await deleteCaptureItems(req, [req.params.id], ['1', 'true'].includes(String(req.query.withRecord)));
  if (!result.deleted && !result.skipped.length) return fail(res, 'Entry not found', 404);
  if (!result.deleted) return fail(res, 'You are not permitted to delete that record', 403);
  return ok(res, result, deleteMessage(result));
}));

/** The intake connectors (watched folder, FTP, email) are shared, deployment-wide systems. */
const intakeAdmin = [requireModuleAccess('capture', true), requireHomeCompany];

/** POST /api/capture-batches/connectors/:id/run — check a connector now instead of waiting for its schedule. */
router.post('/connectors/:id/run', ...intakeAdmin, asyncHandler(async (req, res) => {
  if (!INTAKE_CONNECTORS[req.params.id]) return fail(res, 'Unknown intake connector', 404);
  const result = await pollConnector(req.params.id);
  await logAudit({ userId: req.user.id, action: 'Capture', recordType: 'integration', recordId: req.params.id, detail: `Run now: ${result.message}`, ip: req.ip });
  return result.ok ? ok(res, result, result.message) : fail(res, result.message, 422);
}));

async function watchedConfig() {
  return getIntegrationConfig('watched_folder');
}

/** GET /api/capture-batches/watched-folder/files — inbox (waiting), processed and failed files on the server. */
router.get('/watched-folder/files', ...intakeAdmin, asyncHandler(async (req, res) => {
  const config = await watchedConfig();
  const files = await watchedFolder.listFiles(config);
  return ok(res, { ...files, enabled: Boolean(config.enabled), destinationSet: Boolean(config.defaultFolderId || process.env.CAPTURE_DEFAULT_FOLDER_ID) });
}));

/** POST /api/capture-batches/watched-folder/files — multipart `files`: drop files into the watched folder from the browser. */
router.post('/watched-folder/files', ...intakeAdmin, upload.array('files', 50), asyncHandler(async (req, res) => {
  if (!req.files || !req.files.length) return fail(res, 'At least one file is required', 400);
  const config = await watchedConfig();
  const saved = [];
  for (const f of req.files) {
    // eslint-disable-next-line no-await-in-loop
    saved.push(await watchedFolder.saveToInbox(config, f.originalname, f.buffer));
  }
  await logAudit({ userId: req.user.id, action: 'Upload', recordType: 'integration', recordId: 'watched_folder', detail: `Added ${saved.length} file(s) to the watched folder`, ip: req.ip });
  return ok(res, { saved }, `${saved.length} file(s) added to the watched folder`, 201);
}));

function areaParams(req, res) {
  const { area, name } = req.params;
  if (!watchedFolder.AREAS.includes(area)) {
    fail(res, 'Unknown area', 400);
    return null;
  }
  return { area, name };
}

/** GET /api/capture-batches/watched-folder/files/:area/:name — the raw file (to preview a waiting or failed file). */
router.get('/watched-folder/files/:area/:name', ...intakeAdmin, asyncHandler(async (req, res) => {
  const p = areaParams(req, res);
  if (!p) return undefined;
  try {
    const { buffer, mimeType } = await watchedFolder.readAreaFile(await watchedConfig(), p.area, p.name);
    res.setHeader('Content-Type', mimeType || 'application/octet-stream');
    res.setHeader('Content-Disposition', `inline; filename="${encodeURIComponent(p.name)}"`);
    return res.send(buffer);
  } catch (err) {
    return fail(res, err.code === 'ENOENT' ? 'File not found' : err.message, err.code === 'ENOENT' ? 404 : 400);
  }
}));

/** DELETE /api/capture-batches/watched-folder/files/:area/:name */
router.delete('/watched-folder/files/:area/:name', ...intakeAdmin, asyncHandler(async (req, res) => {
  const p = areaParams(req, res);
  if (!p) return undefined;
  try {
    await watchedFolder.deleteAreaFile(await watchedConfig(), p.area, p.name);
  } catch (err) {
    return fail(res, err.code === 'ENOENT' ? 'File not found' : err.message, err.code === 'ENOENT' ? 404 : 400);
  }
  await logAudit({ userId: req.user.id, action: 'Delete', recordType: 'integration', recordId: 'watched_folder', detail: `Deleted ${p.area}/${p.name}`, ip: req.ip });
  return ok(res, null, 'File deleted');
}));

/** POST /api/capture-batches/watched-folder/files/:area/:name/requeue — put a processed/failed file back in the inbox to capture it again. */
router.post('/watched-folder/files/:area/:name/requeue', ...intakeAdmin, asyncHandler(async (req, res) => {
  const p = areaParams(req, res);
  if (!p) return undefined;
  let saved;
  try {
    saved = await watchedFolder.requeue(await watchedConfig(), p.area, p.name);
  } catch (err) {
    return fail(res, err.code === 'ENOENT' ? 'File not found' : err.message, err.code === 'ENOENT' ? 404 : 400);
  }
  await logAudit({ userId: req.user.id, action: 'Capture', recordType: 'integration', recordId: 'watched_folder', detail: `Re-queued ${p.area}/${p.name}`, ip: req.ip });
  return ok(res, { name: saved }, 'File queued for capture');
}));

/**
 * GET /api/capture-batches/:id — batch detail with per-item outcomes.
 * Selects the same shape as GET / (created_by aliased to the user's name,
 * not the raw id) so CaptureBatchRow.fromJson on the frontend can parse
 * both responses identically.
 */
router.get('/:id', requireModuleAccess('capture'), asyncHandler(async (req, res) => {
  const [[batch]] = await pool.query(
    `SELECT b.id, b.batch_no, b.source, b.status, b.pages, b.documents, b.success_rate,
            b.started_at, b.completed_at, b.created_at, u.full_name AS created_by
     FROM capture_batches b LEFT JOIN users u ON u.id = b.created_by WHERE b.id = ? AND b.company_id = ?`,
    [req.params.id, req.user.companyId]
  );
  if (!batch) return fail(res, 'Batch not found', 404);

  const [items] = await pool.query(
    `SELECT i.id, i.source_file_name, i.status, i.error_message, i.document_id,
            d.record_no, d.title
     FROM capture_batch_items i LEFT JOIN documents d ON d.id = i.document_id
     WHERE i.batch_id = ? ORDER BY i.id`,
    [req.params.id]
  );
  return ok(res, { ...batch, items });
}));

module.exports = router;
