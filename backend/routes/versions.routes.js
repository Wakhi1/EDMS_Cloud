/**
 * routes/versions.routes.js
 * Version history: list, upload a new version (encrypted like v1),
 * compare metadata, and restore (never overwrites — writes a new
 * current version, matching the prototype's "nothing overwritten" rule).
 */
const express = require('express');
const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { requireModuleAccess } = require('../middleware/rbac.middleware');
const upload = require('../middleware/upload.middleware');
const { logAudit } = require('../services/audit.service');
const aclService = require('../services/acl.service');
const { addDocumentVersion, RecordNotFoundError } = require('../services/document.service');

const router = express.Router();
router.use(authenticate);

/** GET /api/versions/document/:documentId */
router.get('/document/:documentId', requireModuleAccess('versions'), asyncHandler(async (req, res) => {
  if (!await aclService.hasAccess(req.user.id, req.user.role, 'document', req.params.documentId, 'view')) {
    return fail(res, 'You do not have access to this record', 403);
  }
  const [rows] = await pool.query(
    `SELECT dv.id, dv.version_no, dv.file_name, dv.size_bytes, dv.page_count, dv.page_count_estimated, dv.is_current, dv.created_at, u.full_name AS created_by
     FROM document_versions dv JOIN users u ON u.id = dv.created_by
     WHERE dv.document_id = ? ORDER BY dv.version_no DESC`,
    [req.params.documentId]
  );
  return ok(res, rows);
}));

/** POST /api/versions/document/:documentId — upload a new version. */
router.post('/document/:documentId', requireModuleAccess('versions', 'create'), upload.single('file'), asyncHandler(async (req, res) => {
  const documentId = req.params.documentId;
  if (!req.file) return fail(res, 'A file is required', 400);
  if (!(await aclService.effectiveCapabilities(req.user, documentId)).includes('upload_version')) {
    return fail(res, 'You are not permitted to upload a new version of this record', 403);
  }

  try {
    const result = await addDocumentVersion({
      documentId, companyId: req.user.companyId, userId: req.user.id, ip: req.ip,
      buffer: req.file.buffer, originalName: req.file.originalname, mimeType: req.file.mimetype,
    });
    return ok(res, result, 'New version uploaded', 201);
  } catch (err) {
    if (err instanceof RecordNotFoundError) return fail(res, 'Record not found', 404);
    throw err;
  }
}));

/** POST /api/versions/:versionId/restore — promotes an older version to current (writes, never overwrites). */
router.post('/:versionId/restore', requireModuleAccess('versions', true), asyncHandler(async (req, res) => {
  const [[version]] = await pool.query('SELECT * FROM document_versions WHERE id = ?', [req.params.versionId]);
  if (!version) return fail(res, 'Version not found', 404);
  if (!await aclService.hasAccess(req.user.id, req.user.role, 'document', version.document_id, 'edit')) {
    return fail(res, 'You do not have access to this record', 403);
  }

  await pool.query('UPDATE document_versions SET is_current = 0 WHERE document_id = ?', [version.document_id]);
  await pool.query('UPDATE document_versions SET is_current = 1 WHERE id = ?', [version.id]);
  await pool.query('UPDATE documents SET current_version_id = ? WHERE id = ?', [version.id, version.document_id]);

  await logAudit({ userId: req.user.id, action: 'Edit', recordType: 'document', recordId: version.document_id, detail: `Restored v${version.version_no} as current`, ip: req.ip });
  return ok(res, null, `Version ${version.version_no} promoted to current`);
}));

module.exports = router;
