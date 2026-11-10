/**
 * routes/documents.routes.js
 * Document repository: search/list, register a new record (encrypt +
 * upload to the active cloud provider), read metadata, and stream a
 * decrypted copy back to an authorised viewer.
 *
 * Encryption flow on upload:
 *   file bytes -> crypto.service.envelopeEncryptFile() -> ciphertext
 *   ciphertext -> storage.service.uploadEncrypted() -> cloud object
 *   wrapped DEK + IVs + auth tags -> document_encryption_keys row
 *
 * Decryption flow on read:
 *   document_encryption_keys row + cloud object -> crypto.service.envelopeDecryptFile()
 *   -> plaintext bytes streamed to the caller (never written unencrypted to disk)
 */
const express = require('express');
const { body, query, validationResult } = require('express-validator');

const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { requireModuleAccess } = require('../middleware/rbac.middleware');
const upload = require('../middleware/upload.middleware');
const { logAudit } = require('../services/audit.service');
const aclService = require('../services/acl.service');
const { envelopeDecryptFile, sha256 } = require('../services/crypto.service');
const storageService = require('../services/storage/storage.service');
const ocrService = require('../services/ocr.service');
const { registerDocument, DuplicateRecordNoError, DuplicateContentError, findDuplicateByContentHash, relocateDocumentStorage } = require('../services/document.service');
const { claimSpecificIndex, releaseIndex, linkIndexToDocument, IndexUnavailableError } = require('../services/recordIndex.service');
const { suggestMemberNumber, suggestDocumentType } = require('../services/classification.service');
const { getSettingBool } = require('../services/settings.service');
const { watermarkPdf } = require('../services/watermark.service');
const { redactBankNumbers } = require('../services/redaction.service');
const { autoTriggerWorkflow } = require('../services/workflow.service');
const logger = require('../config/logger');
const { firstForeignReference, unknownReferenceMessage } = require('../utils/companyScope');

const router = express.Router();
router.use(authenticate);

/**
 * GET /api/documents?query=&folder=&department=&status=&type=
 * Mirrors the repository/search screens: full text, member number,
 * claim reference, folder and department filters.
 */
router.get('/', requireModuleAccess('repository'), asyncHandler(async (req, res) => {
  const { q, folderId, departmentId, status, documentTypeId, captureBatchId } = req.query;
  const clauses = ['d.company_id = ?'];
  const params = [req.user.companyId];

  if (q) {
    clauses.push(
      '(MATCH(d.title) AGAINST (? IN NATURAL LANGUAGE MODE) OR d.record_no LIKE ? OR d.member_number LIKE ? ' +
      'OR MATCH(v.ocr_text) AGAINST (? IN NATURAL LANGUAGE MODE) ' +
      'OR EXISTS (SELECT 1 FROM document_custom_fields cf WHERE cf.document_id = d.id ' +
      'AND (cf.field_label LIKE ? OR MATCH(cf.field_value) AGAINST (? IN NATURAL LANGUAGE MODE))))'
    );
    params.push(q, `%${q}%`, `%${q}%`, q, `%${q}%`, q);
  }
  if (folderId) { clauses.push('d.folder_id = ?'); params.push(folderId); }
  if (departmentId) { clauses.push('d.department_id = ?'); params.push(departmentId); }
  // Archived (soft-deleted) records are Repository's recycle bin — hidden
  // from every default/search listing unless a caller explicitly asks for
  // status='archived' (the recycle bin view itself).
  if (status) { clauses.push('d.status = ?'); params.push(status); }
  else { clauses.push("d.status != 'archived'"); }
  if (documentTypeId) { clauses.push('d.document_type_id = ?'); params.push(documentTypeId); }
  if (captureBatchId) {
    clauses.push('EXISTS (SELECT 1 FROM capture_batch_items cbi WHERE cbi.document_id = d.id AND cbi.batch_id = ?)');
    params.push(captureBatchId);
  }
  // Placeholder/system files (".keep", ".DS_Store", ...) that came in with a
  // storage folder are never records anyone wants to see.
  clauses.push("(v.file_name IS NULL OR v.file_name NOT LIKE '.%')");

  const where = clauses.length ? `WHERE ${clauses.join(' AND ')}` : '';
  const [rows] = await pool.query(
    `SELECT d.id, d.record_no, d.title, d.status, d.classification, d.watermark_mode, d.member_number,
            d.member_name, d.created_at, d.updated_at,
            dt.name AS document_type, dep.name AS department, f.path AS folder_path,
            v.version_no AS current_version_no, u.full_name AS owner_name,
            v.mime_type, v.file_name, v.size_bytes, v.page_count, v.page_count_estimated, dso.provider AS storage_provider
     FROM documents d
     JOIN document_types dt ON dt.id = d.document_type_id
     LEFT JOIN departments dep ON dep.id = d.department_id
     JOIN folders f ON f.id = d.folder_id
     LEFT JOIN document_versions v ON v.id = d.current_version_id
     LEFT JOIN document_storage_objects dso ON dso.id = v.storage_object_id
     JOIN users u ON u.id = d.owner_id
     ${where}
     ORDER BY d.created_at DESC
     LIMIT 200`,
    params
  );
  const accessible = await aclService.filterAccessible(req.user.id, req.user.role, 'document', rows);
  return ok(res, accessible);
}));

/** GET /api/documents/:id — full metadata for the document viewer. */
router.get('/:id', requireModuleAccess('viewer'), asyncHandler(async (req, res) => {
  const [rows] = await pool.query(
    `SELECT d.*, dt.name AS document_type, f.path AS folder_path, u.full_name AS owner_name, dep.name AS department,
            v.page_count, v.page_count_estimated, v.file_name, v.mime_type, v.size_bytes, v.version_no AS current_version_no,
            rc.name AS retention_class_name, dso.provider AS storage_provider
     FROM documents d
     JOIN document_types dt ON dt.id = d.document_type_id
     JOIN folders f ON f.id = d.folder_id
     JOIN users u ON u.id = d.owner_id
     LEFT JOIN departments dep ON dep.id = d.department_id
     LEFT JOIN retention_classes rc ON rc.id = d.retention_class_id
     LEFT JOIN document_versions v ON v.id = d.current_version_id
     LEFT JOIN document_storage_objects dso ON dso.id = v.storage_object_id
     WHERE d.id = ?`,
    [req.params.id]
  );
  if (!rows[0]) return fail(res, 'Record not found', 404);
  if (!await aclService.hasAccess(req.user.id, req.user.role, 'document', rows[0].id, 'view')) {
    return fail(res, 'You do not have access to this record', 403);
  }

  await logAudit({ userId: req.user.id, action: 'View', recordType: 'document', recordId: req.params.id, ip: req.ip });
  return ok(res, rows[0]);
}));

/**
 * POST /api/documents
 * multipart/form-data: file + recordIndexId, title, documentTypeId, folderId,
 * departmentId, memberNumber, memberName, classification, retentionClassId,
 * plus two optional Smart Upload extras:
 *   - storageProviderId / storagePrefix: where the encrypted object
 *     physically lands (defaults to the global active provider / no
 *     prefix, i.e. today's behaviour, when omitted).
 *   - customFields: JSON-encoded array of {label, value} — optional
 *     user-defined tags, stored in document_custom_fields and indexed
 *     alongside title/OCR text in GET /'s search.
 * recordIndexId names an admin-issued record_indexes row (see
 * services/recordIndex.service.js) — the caller picks one from
 * GET /api/record-indexes/available rather than typing/generating a
 * record_no itself. Claimed before registration, released if registration
 * fails, linked to the new document once it succeeds.
 * Registers the record, encrypts the file, uploads it, and writes version 1.
 */
router.post(
  '/',
  requireModuleAccess('capture', true),
  upload.single('file'),
  [
    body('recordIndexId').isInt(),
    body('title').trim().notEmpty(),
    body('documentTypeId').isInt(),
    body('folderId').isInt(),
  ],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
    if (!req.file) return fail(res, 'A file is required', 400);

    const {
      recordIndexId, title, documentTypeId, folderId, departmentId,
      memberNumber, memberName, classification, retentionClassId,
      storageProviderId, storagePrefix, allowDuplicate,
    } = req.body;

    if (storageProviderId && !storageService.providers[storageProviderId]) {
      return fail(res, `"${storageProviderId}" is not a known storage provider`, 400);
    }

    let customFields = [];
    if (req.body.customFields) {
      try {
        customFields = JSON.parse(req.body.customFields);
        if (!Array.isArray(customFields)) throw new Error('not an array');
      } catch {
        return fail(res, 'customFields must be a JSON array of {label, value}', 400);
      }
    }

    let claimedIndex;
    try {
      claimedIndex = await claimSpecificIndex({ recordIndexId: Number(recordIndexId), documentTypeId: Number(documentTypeId), companyId: req.user.companyId });
    } catch (err) {
      if (err instanceof IndexUnavailableError) return fail(res, err.message, 409);
      throw err;
    }

    try {
      const result = await registerDocument({
        buffer: req.file.buffer, originalName: req.file.originalname, mimeType: req.file.mimetype,
        recordNo: claimedIndex.indexValue, title, documentTypeId, folderId, departmentId,
        memberNumber, memberName, classification, retentionClassId,
        storageProviderId, storagePrefix, customFields,
        userId: req.user.id, ip: req.ip,
        allowDuplicate: allowDuplicate === true || allowDuplicate === 'true',
      });
      await linkIndexToDocument(claimedIndex.id, result.id);

      // Auto-route into a matching workflow, if one's configured — never
      // let a routing failure undo a registration that already succeeded.
      autoTriggerWorkflow({
        documentId: result.id, documentTypeId: Number(documentTypeId), folderId: Number(folderId), ip: req.ip,
      }).catch((err) => logger.error('Auto-trigger workflow failed', { error: err.message, documentId: result.id }));

      return ok(res, result, 'Record registered', 201);
    } catch (err) {
      await releaseIndex(claimedIndex.id);
      if (err instanceof DuplicateRecordNoError) return fail(res, err.message, 409);
      if (err instanceof DuplicateContentError) return fail(res, err.message, 409, { existingDocument: err.existing });
      throw err;
    }
  })
);

/**
 * POST /api/documents/ocr-preview
 * Stateless — multipart `file` only, no metadata required. Runs the same
 * extraction service used at registration time but writes NOTHING to the
 * database or storage. Used by Smart Upload to populate a review table
 * with suggested fields before the user commits (and calls POST / per
 * file, separately, with the fields they've reviewed/edited).
 */
router.post('/ocr-preview', requireModuleAccess('capture', true), upload.single('file'), asyncHandler(async (req, res) => {
  if (!req.file) return fail(res, 'A file is required', 400);

  const ocrResult = await ocrService.extractText(req.file.buffer, req.file.mimetype, req.file.originalname);
  const suggestedType = await suggestDocumentType({
    text: ocrResult.text, fileName: req.file.originalname, companyId: req.user.companyId,
  });
  const suggestedDocumentTypeId = suggestedType ? suggestedType.id : null;
  const duplicateOf = await findDuplicateByContentHash(sha256(req.file.buffer), req.user.companyId);

  return ok(res, {
    text: ocrResult.text,
    confidence: ocrResult.confidence,
    duplicateOf,
    suggestedDocumentTypeId,
    suggestedTypeMatched: suggestedType ? suggestedType.matched : false,
    suggestedMemberNumber: suggestMemberNumber(ocrResult.text) || suggestMemberNumber(req.file.originalname),
  });
}));

/**
 * GET /api/documents/:id/content
 * Streams the current version back to the browser. For app-encrypted
 * documents (is_encrypted = 1, the normal upload path), ciphertext is
 * fetched and decrypted in memory, never touching disk unencrypted. For
 * imported documents (is_encrypted = 0 — content this app read in place
 * from a storage bucket rather than encrypting itself, see
 * services/import.service.js) the bytes are already plaintext and are
 * streamed as-is; document_encryption_keys has no row for these, hence
 * the LEFT JOIN.
 */
router.get('/:id/content', requireModuleAccess('viewer'), asyncHandler(async (req, res) => {
  const [rows] = await pool.query(
    `SELECT dv.id AS version_id, dv.file_name, dv.mime_type, dso.*,
            dek.wrapped_dek, dek.dek_iv, dek.dek_auth_tag, dek.file_iv, dek.file_auth_tag,
            d.classification, d.status, d.watermark_mode
     FROM documents d
     JOIN document_versions dv ON dv.id = d.current_version_id
     JOIN document_storage_objects dso ON dso.id = dv.storage_object_id
     LEFT JOIN document_encryption_keys dek ON dek.document_version_id = dv.id
     WHERE d.id = ?`,
    [req.params.id]
  );
  const row = rows[0];
  if (!row) return fail(res, 'Record or content not found', 404);
  if (!await aclService.hasAccess(req.user.id, req.user.role, 'document', req.params.id, 'view')) {
    return fail(res, 'You do not have access to this record', 403);
  }

  const reasonRequired = await getSettingBool('confidential_reason_required', true);
  if (row.classification === 'confidential' && reasonRequired && !req.query.reason) {
    return fail(res, 'Confidential records require a stated reason to open (pass ?reason=...)', 400);
  }

  const fetchedFile = await storageService.downloadEncrypted(row);
  let plaintext = row.is_encrypted
    ? envelopeDecryptFile({
        encryptedFile: fetchedFile,
        fileIv: row.file_iv,
        fileAuthTag: row.file_auth_tag,
        wrappedDek: row.wrapped_dek,
        dekIv: row.dek_iv,
        dekAuthTag: row.dek_auth_tag,
      })
    : fetchedFile;

  const crypto = require('crypto');
  const actualChecksum = crypto.createHash('sha256').update(plaintext).digest('hex');
  if (actualChecksum !== row.checksum_sha256) {
    return fail(res, 'Integrity check failed — content does not match the stored checksum', 500);
  }

  const shouldWatermark = row.watermark_mode === 'on'
    || (row.watermark_mode === 'inherit' && await getSettingBool('watermark_downloads', true));
  if (row.mime_type === 'application/pdf' && shouldWatermark) {
    plaintext = await watermarkPdf(plaintext);
  }

  await logAudit({
    userId: req.user.id, action: 'Download', recordType: 'document', recordId: req.params.id,
    detail: row.classification === 'confidential' && req.query.reason ? `Reason: ${req.query.reason}` : null, ip: req.ip,
  });

  res.setHeader('Content-Type', row.mime_type);
  res.setHeader('Content-Disposition', `inline; filename="${row.file_name}"`);
  return res.send(plaintext);
}));

/**
 * GET /api/documents/:id/ocr-text
 * Separate from the metadata endpoint since ocr_text is MEDIUMTEXT and
 * the viewer only needs it when the "Extracted text" panel is opened.
 */
router.get('/:id/ocr-text', requireModuleAccess('viewer'), asyncHandler(async (req, res) => {
  const [[row]] = await pool.query(
    `SELECT dv.ocr_text, dv.version_no
     FROM documents d JOIN document_versions dv ON dv.id = d.current_version_id
     WHERE d.id = ?`,
    [req.params.id]
  );
  if (!row) return fail(res, 'Record not found', 404);
  if (!await aclService.hasAccess(req.user.id, req.user.role, 'document', req.params.id, 'view')) {
    return fail(res, 'You do not have access to this record', 403);
  }

  let text = row.ocr_text;
  if (await getSettingBool('redact_bank_numbers', true)) {
    text = redactBankNumbers(text, { role: req.user.role });
  }
  return ok(res, { text, versionNo: row.version_no });
}));

/** PUT /api/documents/:id — edit metadata (title/type/folder/department/member fields/classification). Does not touch file content or versions. */
router.put(
  '/:id',
  requireModuleAccess('repository', true),
  [body('title').optional().trim().notEmpty()],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());

    const [[doc]] = await pool.query('SELECT id, folder_id FROM documents WHERE id = ?', [req.params.id]);
    if (!doc) return fail(res, 'Record not found', 404);
    if (!await aclService.hasAccess(req.user.id, req.user.role, 'document', doc.id, 'edit')) {
      return fail(res, 'You do not have access to this record', 403);
    }

    const { title, documentTypeId, folderId, departmentId, memberNumber, memberName, classification, retentionClassId, watermarkMode } = req.body;
    if (watermarkMode !== undefined && !['inherit', 'on', 'off'].includes(watermarkMode)) {
      return fail(res, 'watermarkMode must be one of inherit, on, off', 422);
    }
    const foreign = await firstForeignReference(req.user.companyId, {
      folders: folderId, document_types: documentTypeId, departments: departmentId, retention_classes: retentionClassId,
    });
    if (foreign) return fail(res, unknownReferenceMessage(foreign), 422);

    // Move the physical file to the destination folder's storage provider
    // (if different) before the folder_id column itself changes, so a
    // storage failure here aborts the whole move instead of leaving the
    // record pointing at a folder its file was never actually relocated to.
    if (folderId && Number(folderId) !== doc.folder_id) {
      await relocateDocumentStorage(req.params.id, Number(folderId), { userId: req.user.id, ip: req.ip });
    }

    await pool.query(
      `UPDATE documents SET
         title = COALESCE(?, title),
         document_type_id = COALESCE(?, document_type_id),
         folder_id = COALESCE(?, folder_id),
         department_id = COALESCE(?, department_id),
         member_number = COALESCE(?, member_number),
         member_name = COALESCE(?, member_name),
         classification = COALESCE(?, classification),
         retention_class_id = COALESCE(?, retention_class_id),
         watermark_mode = COALESCE(?, watermark_mode)
       WHERE id = ?`,
      [title || null, documentTypeId || null, folderId || null, departmentId || null,
       memberNumber || null, memberName || null, classification || null, retentionClassId || null, watermarkMode || null, req.params.id]
    );
    await logAudit({ userId: req.user.id, action: 'Edit', recordType: 'document', recordId: req.params.id, ip: req.ip });
    return ok(res, null, 'Record updated');
  })
);

/** DELETE /api/documents/:id — archives (records-integrity: never hard-deletes a registered document). */
router.delete('/:id', requireModuleAccess('repository', true), asyncHandler(async (req, res) => {
  const [[doc]] = await pool.query('SELECT id, record_no, status FROM documents WHERE id = ?', [req.params.id]);
  if (!doc) return fail(res, 'Record not found', 404);
  if (!await aclService.hasAccess(req.user.id, req.user.role, 'document', doc.id, 'edit')) {
    return fail(res, 'You do not have access to this record', 403);
  }
  if (doc.status === 'disposed') return fail(res, 'Record is already disposed', 409);

  await pool.query('UPDATE documents SET status = "archived" WHERE id = ?', [req.params.id]);
  await logAudit({ userId: req.user.id, action: 'Delete', recordType: 'document', recordId: req.params.id, detail: `${doc.record_no} archived`, ip: req.ip });
  return ok(res, null, 'Record archived');
}));

/**
 * POST /api/documents/recycle-bin/empty — permanently disposes every
 * archived (recycle-bin) record the caller has edit access to. Same
 * terminal state as retention.routes.js's dispose action — never a raw
 * SQL DELETE, records-integrity: nothing registered here is ever truly
 * erased, only marked disposed (and excluded from every normal listing).
 */
router.post('/recycle-bin/empty', requireModuleAccess('repository', true), asyncHandler(async (req, res) => {
  const [docs] = await pool.query(`SELECT id, record_no FROM documents WHERE status = 'archived' AND company_id = ?`, [req.user.companyId]);
  let disposed = 0;
  for (const doc of docs) {
    // eslint-disable-next-line no-await-in-loop
    if (!await aclService.hasAccess(req.user.id, req.user.role, 'document', doc.id, 'edit')) continue;
    // eslint-disable-next-line no-await-in-loop
    await pool.query(`UPDATE documents SET status = 'disposed' WHERE id = ?`, [doc.id]);
    // eslint-disable-next-line no-await-in-loop
    await logAudit({ userId: req.user.id, action: 'Disposal', recordType: 'document', recordId: doc.id, detail: `${doc.record_no} permanently disposed via empty recycle bin`, ip: req.ip });
    disposed += 1;
  }
  return ok(res, { disposed }, disposed ? `${disposed} record(s) permanently disposed` : 'Recycle bin is already empty');
}));

/** POST /api/documents/:id/restore — takes an archived record out of the recycle bin, back to 'draft'. */
router.post('/:id/restore', requireModuleAccess('repository', true), asyncHandler(async (req, res) => {
  const [[doc]] = await pool.query('SELECT id, record_no, status FROM documents WHERE id = ?', [req.params.id]);
  if (!doc) return fail(res, 'Record not found', 404);
  if (!await aclService.hasAccess(req.user.id, req.user.role, 'document', doc.id, 'edit')) {
    return fail(res, 'You do not have access to this record', 403);
  }
  if (doc.status !== 'archived') return fail(res, 'Record is not in the recycle bin', 409);

  await pool.query('UPDATE documents SET status = "draft" WHERE id = ?', [req.params.id]);
  await logAudit({ userId: req.user.id, action: 'Edit', recordType: 'document', recordId: req.params.id, detail: `${doc.record_no} restored from recycle bin`, ip: req.ip });
  return ok(res, null, 'Record restored');
}));

/** POST /api/documents/:id/declare-final — starts the retention clock. */
router.post('/:id/declare-final', requireModuleAccess('repository', true), asyncHandler(async (req, res) => {
  const [[doc]] = await pool.query(
    `SELECT d.*, rc.retention_years FROM documents d LEFT JOIN retention_classes rc ON rc.id = d.retention_class_id WHERE d.id = ?`,
    [req.params.id]
  );
  if (!doc) return fail(res, 'Record not found', 404);
  if (!await aclService.hasAccess(req.user.id, req.user.role, 'document', doc.id, 'edit')) {
    return fail(res, 'You do not have access to this record', 403);
  }

  // A class whose clock starts on capture (document.service.js
  // retentionAtCapture) already started it at upload — declaring the record
  // final then only changes its status, never resets the clock.
  if (doc.retention_start_at) {
    await pool.query("UPDATE documents SET status = 'declared_final' WHERE id = ?", [req.params.id]);
    await logAudit({ userId: req.user.id, action: 'Declare record', recordType: 'document', recordId: req.params.id, ip: req.ip });
    return ok(res, null, 'Record declared final — its retention period started when it was captured');
  }

  const dueAt = doc.retention_years
    ? `DATE_ADD(NOW(), INTERVAL ${Number(doc.retention_years)} YEAR)`
    : 'NULL';

  await pool.query(
    `UPDATE documents SET status = 'declared_final', retention_start_at = NOW(), retention_due_at = ${dueAt} WHERE id = ?`,
    [req.params.id]
  );
  await logAudit({ userId: req.user.id, action: 'Declare record', recordType: 'document', recordId: req.params.id, ip: req.ip });
  return ok(res, null, 'Record declared final — retention clock started');
}));

module.exports = router;
