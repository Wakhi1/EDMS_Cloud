/**
 * routes/folders.routes.js
 * Folder tree (Pension Claims / 2026 / Retirement, Contributions,
 * Statements, Payouts, Governance ...).
 */
const express = require('express');
const { body, validationResult } = require('express-validator');

const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { requireModuleAccess } = require('../middleware/rbac.middleware');
const { logAudit } = require('../services/audit.service');
const aclService = require('../services/acl.service');
const storageService = require('../services/storage/storage.service');
const { firstForeignReference, unknownReferenceMessage } = require('../utils/companyScope');

const router = express.Router();
router.use(authenticate);

/** GET /api/folders?departmentId=&retentionClassId= — flat list (client builds the tree from parent_id). */
router.get('/', requireModuleAccess('repository'), asyncHandler(async (req, res) => {
  const { departmentId, retentionClassId } = req.query;
  const clauses = ['f.company_id = ?'];
  const params = [req.user.companyId];
  if (departmentId) { clauses.push('f.department_id = ?'); params.push(departmentId); }
  if (retentionClassId) { clauses.push('f.retention_class_id = ?'); params.push(retentionClassId); }
  const where = clauses.length ? `WHERE ${clauses.join(' AND ')}` : '';

  // storage_providers: comma-separated distinct providers used by this
  // folder's own (direct, non-recursive) documents — not their
  // subfolders' — so the file plan can show a location icon per folder
  // without a second round trip. NULL when the folder has no documents.
  const [rows] = await pool.query(
    `SELECT f.*, rc.name AS retention_class_name, si.name AS storage_provider_name,
            (SELECT GROUP_CONCAT(DISTINCT dso.provider)
             FROM documents d
             JOIN document_versions dv ON dv.id = d.current_version_id
             JOIN document_storage_objects dso ON dso.id = dv.storage_object_id
             WHERE d.folder_id = f.id AND d.status != 'archived') AS storage_providers
     FROM folders f
     LEFT JOIN retention_classes rc ON rc.id = f.retention_class_id
     LEFT JOIN integrations si ON si.id = f.storage_provider_id
     ${where} ORDER BY f.path`,
    params
  );
  const accessible = await aclService.filterAccessible(req.user.id, req.user.role, 'folder', rows);
  return ok(res, accessible);
}));

/** POST /api/folders */
router.post(
  '/',
  requireModuleAccess('repository', 'create'),
  [body('name').trim().notEmpty()],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());

    const { name, parentId, departmentId, retentionClassId, storageProviderId, storagePrefix } = req.body;
    if (storageProviderId && !storageService.providers[storageProviderId]) {
      return fail(res, `"${storageProviderId}" is not a known storage provider`, 422);
    }
    const foreign = await firstForeignReference(req.user.companyId, { departments: departmentId, retention_classes: retentionClassId });
    if (foreign) return fail(res, unknownReferenceMessage(foreign), 422);
    let path = name;
    if (parentId) {
      const [[parent]] = await pool.query('SELECT path FROM folders WHERE id = ? AND company_id = ?', [parentId, req.user.companyId]);
      if (!parent) return fail(res, 'Parent folder not found', 404);
      path = `${parent.path} / ${name}`;
    }

    const [result] = await pool.query(
      `INSERT INTO folders (company_id, parent_id, name, path, department_id, retention_class_id, storage_provider_id, storage_prefix, created_by)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [req.user.companyId, parentId || null, name, path, departmentId || null, retentionClassId || null,
       storageProviderId || null, storagePrefix || null, req.user.id]
    );

    await logAudit({ userId: req.user.id, action: 'Create', recordType: 'folder', recordId: result.insertId, detail: path, ip: req.ip });
    return ok(res, { id: result.insertId, path }, 'Folder created', 201);
  })
);

/** PUT /api/folders/:id — rename and/or reassign department/retention class. Moving to a new parent recomputes path for the folder and all descendants. */
router.put(
  '/:id',
  requireModuleAccess('repository', true),
  [body('name').optional().trim().notEmpty()],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());

    const [[folder]] = await pool.query('SELECT * FROM folders WHERE id = ?', [req.params.id]);
    if (!folder) return fail(res, 'Folder not found', 404);
    if (!await aclService.hasAccess(req.user.id, req.user.role, 'folder', folder.id, 'edit')) {
      return fail(res, 'You do not have access to this folder', 403);
    }

    const { name, parentId, departmentId, retentionClassId, storageProviderId, storagePrefix } = req.body;
    if (storageProviderId && !storageService.providers[storageProviderId]) {
      return fail(res, `"${storageProviderId}" is not a known storage provider`, 422);
    }
    const foreign = await firstForeignReference(req.user.companyId, { departments: departmentId, retention_classes: retentionClassId });
    if (foreign) return fail(res, unknownReferenceMessage(foreign), 422);
    const newName = name !== undefined ? name : folder.name;
    const newParentId = parentId !== undefined ? (parentId || null) : folder.parent_id;
    const newStorageProviderId = storageProviderId !== undefined ? (storageProviderId || null) : folder.storage_provider_id;
    const newStoragePrefix = storagePrefix !== undefined ? (storagePrefix || null) : folder.storage_prefix;

    let newPath = newName;
    if (newParentId) {
      if (Number(newParentId) === folder.id) return fail(res, 'A folder cannot be its own parent', 400);
      const [[parent]] = await pool.query('SELECT path FROM folders WHERE id = ? AND company_id = ?', [newParentId, req.user.companyId]);
      if (!parent) return fail(res, 'Parent folder not found', 404);
      newPath = `${parent.path} / ${newName}`;
    }

    const conn = await pool.getConnection();
    try {
      await conn.beginTransaction();
      const oldPath = folder.path;
      await conn.query(
        `UPDATE folders SET name = ?, path = ?, parent_id = ?, department_id = COALESCE(?, department_id), retention_class_id = ?,
                storage_provider_id = ?, storage_prefix = ?
         WHERE id = ?`,
        [newName, newPath, newParentId, departmentId !== undefined ? departmentId : null,
         retentionClassId !== undefined ? (retentionClassId || null) : folder.retention_class_id,
         newStorageProviderId, newStoragePrefix, folder.id]
      );
      if (oldPath !== newPath) {
        // Re-prefix every descendant's materialised path — this company's
        // only: another organisation can have a folder with the same path.
        await conn.query(
          `UPDATE folders SET path = CONCAT(?, SUBSTRING(path, ?)) WHERE path LIKE ? AND company_id = ?`,
          [newPath, oldPath.length + 1, `${oldPath} / %`, folder.company_id]
        );
      }
      await conn.commit();
    } catch (err) {
      await conn.rollback();
      throw err;
    } finally {
      conn.release();
    }

    await logAudit({ userId: req.user.id, action: 'Edit', recordType: 'folder', recordId: req.params.id, detail: newPath, ip: req.ip });
    return ok(res, { path: newPath }, 'Folder updated');
  })
);

/** DELETE /api/folders/:id — refuses if the folder has documents or subfolders. */
router.delete('/:id', requireModuleAccess('repository', 'delete'), asyncHandler(async (req, res) => {
  const [[folder]] = await pool.query('SELECT id, path FROM folders WHERE id = ?', [req.params.id]);
  if (!folder) return fail(res, 'Folder not found', 404);
  if (!await aclService.hasAccess(req.user.id, req.user.role, 'folder', folder.id, 'edit')) {
    return fail(res, 'You do not have access to this folder', 403);
  }

  const [[{ childCount }]] = await pool.query('SELECT COUNT(*) AS childCount FROM folders WHERE parent_id = ?', [req.params.id]);
  if (childCount > 0) return fail(res, 'Cannot delete a folder that contains subfolders', 409);

  const [[{ docCount }]] = await pool.query('SELECT COUNT(*) AS docCount FROM documents WHERE folder_id = ?', [req.params.id]);
  if (docCount > 0) return fail(res, 'Cannot delete a folder that contains documents', 409);

  await pool.query('DELETE FROM folders WHERE id = ?', [req.params.id]);
  await logAudit({ userId: req.user.id, action: 'Delete', recordType: 'folder', recordId: req.params.id, detail: folder.path, ip: req.ip });
  return ok(res, null, 'Folder deleted');
}));

module.exports = router;
