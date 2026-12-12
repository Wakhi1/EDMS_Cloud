/**
 * routes/checklists.routes.js
 * Dynamic document checklists for clients (services/checklist.service.js).
 *
 * Checklist types — the builder (Clients module, "configure" action to change):
 *   GET    /api/checklists/types                 ?all=1 includes inactive types
 *   GET    /api/checklists/types/:id             with its items
 *   POST   /api/checklists/types                 { name, description, documentTypeId, folderId, namingPattern, sanitizeNames, items: [{ label, isMandatory, description, documentTypeId }] }
 *   PUT    /api/checklists/types/:id
 *   POST   /api/checklists/types/:id/duplicate   { name }
 *   DELETE /api/checklists/types/:id             deactivated instead when clients use it
 *   POST   /api/checklists/types/:id/items
 *   PUT    /api/checklists/types/:id/items/order { itemIds: [...] }
 *   PUT    /api/checklists/types/:id/items/:itemId
 *   DELETE /api/checklists/types/:id/items/:itemId   retired instead when files were uploaded for it
 *
 * Client checklists (Clients module view / edit / delete):
 *   GET    /api/checklists/client/:clientId
 *   POST   /api/checklists/client/:clientId      { checklistTypeId }
 *   GET    /api/checklists/:id                   header, items, counters
 *   DELETE /api/checklists/:id                   uploaded records stay, linked to the client
 *   POST   /api/checklists/:id/items/:itemId/file   multipart file [+ fileName, sanitize, allowDuplicate]
 *   PUT    /api/checklists/:id/items/:itemId/file   { fileName, sanitize }
 *   DELETE /api/checklists/:id/items/:itemId/file   ?archiveRecord=1 also moves the record to the recycle bin
 *
 * Every change to a client checklist answers with the whole checklist, so
 * the app's counters update from one response.
 */
const express = require('express');
const { body, validationResult } = require('express-validator');

const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { requireModuleAccess } = require('../middleware/rbac.middleware');
const upload = require('../middleware/upload.middleware');
const { logAudit } = require('../services/audit.service');
const { firstForeignReference, unknownReferenceMessage } = require('../utils/companyScope');
const { DuplicateContentError, DuplicateRecordNoError } = require('../services/document.service');
const { IndexUnavailableError, NoAvailableIndexError } = require('../services/recordIndex.service');
const checklists = require('../services/checklist.service');
const access = require('../services/access.service');
const profile = require('../services/clientProfile.service');
const staging = require('../services/uploadStaging.service');
const { validatePattern, DEFAULT_PATTERN } = require('../utils/checklistFileName');

const router = express.Router();
router.use(authenticate);

const view = requireModuleAccess('clients');
const configure = requireModuleAccess('clients', 'configure');

const bool = (v) => v === true || v === 1 || v === '1' || v === 'true';
const nullableId = (v) => (v === undefined || v === null || v === '' ? null : Number(v));

function invalid(req, res) {
  const errors = validationResult(req);
  if (errors.isEmpty()) return false;
  fail(res, 'Validation failed', 422, errors.array());
  return true;
}

/** Turns service errors into responses; anything else goes to the error handler. */
function handled(res, err) {
  if (err instanceof checklists.ChecklistError) return fail(res, err.message, err.status, err.data);
  if (err instanceof DuplicateContentError) return fail(res, err.message, 409, { existingDocument: err.existing });
  if (err instanceof DuplicateRecordNoError || err instanceof IndexUnavailableError) return fail(res, err.message, 409);
  if (err instanceof NoAvailableIndexError) return fail(res, err.message, 409);
  if (err instanceof staging.UploadError) return fail(res, err.message, err.status);
  throw err;
}

// ── Checklist types ──────────────────────────────────────────────────

const typeValidators = (partial) => [
  (partial ? body('name').optional() : body('name')).trim().notEmpty().withMessage('A name is required').isLength({ max: 150 }),
  body('description').optional({ values: 'null' }).isLength({ max: 500 }),
  body('documentTypeId').optional({ values: 'null' }).isInt(),
  body('folderId').optional({ values: 'null' }).isInt(),
  body('namingPattern').optional({ values: 'null' }).isString(),
  body('items').optional().isArray({ max: 200 }),
  body('items.*.label').optional().trim().notEmpty().isLength({ max: 190 }),
];

async function typeReferenceError(companyId, b) {
  const itemTypes = Array.isArray(b.items) ? b.items.map((i) => i && i.documentTypeId).filter(Boolean) : [];
  const foreign = await firstForeignReference(companyId, {
    document_types: [b.documentTypeId, ...itemTypes].filter((v) => v !== undefined && v !== null && v !== ''),
    folders: b.folderId,
  });
  if (foreign) return unknownReferenceMessage(foreign);
  if (b.namingPattern !== undefined && b.namingPattern !== null) return validatePattern(b.namingPattern);
  return null;
}

async function nameTaken(companyId, name, exceptId) {
  const [[row]] = await pool.query(
    'SELECT id FROM checklist_types WHERE company_id = ? AND name = ? AND id <> ?',
    [companyId, String(name).trim(), exceptId || 0]
  );
  return Boolean(row);
}

async function insertItems(conn, companyId, typeId, items, startOrder = 0) {
  const rows = items
    .filter((i) => i && String(i.label || '').trim())
    .map((i, n) => [companyId, typeId, String(i.label).trim().slice(0, 190), i.description ? String(i.description).slice(0, 500) : null,
      i.isMandatory === undefined ? 1 : (bool(i.isMandatory) ? 1 : 0), startOrder + n + 1, nullableId(i.documentTypeId)]);
  if (rows.length) {
    await conn.query(
      'INSERT INTO checklist_type_items (company_id, checklist_type_id, label, description, is_mandatory, sort_order, document_type_id) VALUES ?',
      [rows]
    );
  }
  return rows.length;
}

/** GET /api/checklists/types */
router.get('/types', view, asyncHandler(async (req, res) => ok(res, await checklists.listTypes(req.user.companyId, { includeInactive: bool(req.query.all) }))));

/** GET /api/checklists/types/:id */
router.get('/types/:id', view, asyncHandler(async (req, res) => {
  const type = await checklists.getType(req.user.companyId, req.params.id);
  if (!type) return fail(res, 'Checklist type not found', 404);
  return ok(res, type);
}));

/** POST /api/checklists/types */
router.post('/types', configure, typeValidators(false), asyncHandler(async (req, res) => {
  if (invalid(req, res)) return undefined;
  const b = req.body;
  const refError = await typeReferenceError(req.user.companyId, b);
  if (refError) return fail(res, refError, 422);
  if (await nameTaken(req.user.companyId, b.name)) return fail(res, `A checklist type called "${b.name.trim()}" already exists`, 409);

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [result] = await conn.query(
      `INSERT INTO checklist_types (company_id, name, description, document_type_id, folder_id, naming_pattern, sanitize_names, is_active, created_by)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [req.user.companyId, b.name.trim(), b.description || null, nullableId(b.documentTypeId), nullableId(b.folderId),
        (b.namingPattern || DEFAULT_PATTERN).trim(), b.sanitizeNames === undefined ? 1 : (bool(b.sanitizeNames) ? 1 : 0),
        b.isActive === undefined ? 1 : (bool(b.isActive) ? 1 : 0), req.user.id]
    );
    await insertItems(conn, req.user.companyId, result.insertId, b.items || []);
    await conn.commit();
    await logAudit({ userId: req.user.id, action: 'Create', recordType: 'checklist_type', recordId: result.insertId, detail: b.name.trim(), ip: req.ip });
    return ok(res, await checklists.getType(req.user.companyId, result.insertId), 'Checklist type created', 201);
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}));

/** PUT /api/checklists/types/:id */
router.put('/types/:id', configure, typeValidators(true), asyncHandler(async (req, res) => {
  if (invalid(req, res)) return undefined;
  const type = await checklists.getType(req.user.companyId, req.params.id);
  if (!type) return fail(res, 'Checklist type not found', 404);
  const b = req.body;
  const refError = await typeReferenceError(req.user.companyId, { ...b, items: undefined });
  if (refError) return fail(res, refError, 422);
  if (b.name !== undefined && await nameTaken(req.user.companyId, b.name, type.id)) return fail(res, `A checklist type called "${b.name.trim()}" already exists`, 409);

  const map = {
    name: ['name', (v) => String(v).trim()],
    description: ['description', (v) => v || null],
    documentTypeId: ['document_type_id', nullableId],
    folderId: ['folder_id', nullableId],
    namingPattern: ['naming_pattern', (v) => (v ? String(v).trim() : DEFAULT_PATTERN)],
    sanitizeNames: ['sanitize_names', (v) => (bool(v) ? 1 : 0)],
    isActive: ['is_active', (v) => (bool(v) ? 1 : 0)],
  };
  const sets = [];
  const vals = [];
  for (const [key, [col, conv]] of Object.entries(map)) {
    if (Object.prototype.hasOwnProperty.call(b, key)) { sets.push(`${col} = ?`); vals.push(conv(b[key])); }
  }
  if (sets.length) await pool.query(`UPDATE checklist_types SET ${sets.join(', ')} WHERE id = ?`, [...vals, type.id]);
  await logAudit({ userId: req.user.id, action: 'Edit', recordType: 'checklist_type', recordId: type.id, detail: type.name, ip: req.ip });
  return ok(res, await checklists.getType(req.user.companyId, type.id), 'Checklist type updated');
}));

/** POST /api/checklists/types/:id/duplicate — a copy with the same items, as a starting point for a similar type. */
router.post('/types/:id/duplicate', configure, [body('name').trim().notEmpty().isLength({ max: 150 })], asyncHandler(async (req, res) => {
  if (invalid(req, res)) return undefined;
  const type = await checklists.getType(req.user.companyId, req.params.id);
  if (!type) return fail(res, 'Checklist type not found', 404);
  if (await nameTaken(req.user.companyId, req.body.name)) return fail(res, `A checklist type called "${req.body.name.trim()}" already exists`, 409);
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const [result] = await conn.query(
      `INSERT INTO checklist_types (company_id, name, description, document_type_id, folder_id, naming_pattern, sanitize_names, is_active, created_by)
       VALUES (?, ?, ?, ?, ?, ?, ?, 1, ?)`,
      [req.user.companyId, req.body.name.trim(), type.description, type.document_type_id, type.folder_id, type.naming_pattern, type.sanitize_names, req.user.id]
    );
    await insertItems(conn, req.user.companyId, result.insertId, type.items.map((i) => ({
      label: i.label, description: i.description, isMandatory: i.is_mandatory, documentTypeId: i.document_type_id,
    })));
    await conn.commit();
    await logAudit({ userId: req.user.id, action: 'Create', recordType: 'checklist_type', recordId: result.insertId, detail: `${req.body.name.trim()} (copy of ${type.name})`, ip: req.ip });
    return ok(res, await checklists.getType(req.user.companyId, result.insertId), 'Checklist type duplicated', 201);
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}));

/** DELETE /api/checklists/types/:id — deleted when unused; deactivated (hidden from new checklists) when clients use it. */
router.delete('/types/:id', configure, asyncHandler(async (req, res) => {
  const type = await checklists.getType(req.user.companyId, req.params.id);
  if (!type) return fail(res, 'Checklist type not found', 404);
  const [[used]] = await pool.query('SELECT COUNT(*) AS n FROM client_checklists WHERE checklist_type_id = ?', [type.id]);
  if (Number(used.n) > 0) {
    await pool.query('UPDATE checklist_types SET is_active = 0 WHERE id = ?', [type.id]);
    await logAudit({ userId: req.user.id, action: 'Edit', recordType: 'checklist_type', recordId: type.id, detail: `${type.name} deactivated (${used.n} client checklist(s) use it)`, ip: req.ip });
    return ok(res, { deactivated: true }, `${used.n} client checklist(s) use "${type.name}", so it was deactivated instead of deleted`);
  }
  await pool.query('DELETE FROM checklist_type_items WHERE checklist_type_id = ?', [type.id]);
  await pool.query('DELETE FROM checklist_types WHERE id = ?', [type.id]);
  await logAudit({ userId: req.user.id, action: 'Delete', recordType: 'checklist_type', recordId: type.id, detail: type.name, ip: req.ip });
  return ok(res, { deactivated: false }, 'Checklist type deleted');
}));

const itemValidators = (partial) => [
  (partial ? body('label').optional() : body('label')).trim().notEmpty().withMessage('A document label is required').isLength({ max: 190 }),
  body('description').optional({ values: 'null' }).isLength({ max: 500 }),
  body('documentTypeId').optional({ values: 'null' }).isInt(),
];

/** POST /api/checklists/types/:id/items — added at the end. */
router.post('/types/:id/items', configure, itemValidators(false), asyncHandler(async (req, res) => {
  if (invalid(req, res)) return undefined;
  const type = await checklists.getType(req.user.companyId, req.params.id);
  if (!type) return fail(res, 'Checklist type not found', 404);
  const foreign = await firstForeignReference(req.user.companyId, { document_types: req.body.documentTypeId });
  if (foreign) return fail(res, unknownReferenceMessage(foreign), 422);
  const maxOrder = type.items.reduce((m, i) => Math.max(m, i.sort_order), 0);
  await insertItems(pool, req.user.companyId, type.id, [req.body], maxOrder);
  await logAudit({ userId: req.user.id, action: 'Edit', recordType: 'checklist_type', recordId: type.id, detail: `${type.name}: added ${req.body.label}`, ip: req.ip });
  return ok(res, await checklists.getType(req.user.companyId, type.id), 'Item added', 201);
}));

/** PUT /api/checklists/types/:id/items/order — { itemIds } in the new order. */
router.put('/types/:id/items/order', configure, [body('itemIds').isArray({ min: 1 })], asyncHandler(async (req, res) => {
  if (invalid(req, res)) return undefined;
  const type = await checklists.getType(req.user.companyId, req.params.id);
  if (!type) return fail(res, 'Checklist type not found', 404);
  const ids = req.body.itemIds.map(Number);
  const known = new Set(type.items.map((i) => i.id));
  if (ids.some((id) => !known.has(id))) return fail(res, 'The order names an item that is not on this checklist type', 422);
  // Items left out keep their relative order, after the ones named.
  const rest = type.items.map((i) => i.id).filter((id) => !ids.includes(id));
  const order = [...ids, ...rest];
  for (let n = 0; n < order.length; n += 1) {
    // eslint-disable-next-line no-await-in-loop
    await pool.query('UPDATE checklist_type_items SET sort_order = ? WHERE id = ?', [n + 1, order[n]]);
  }
  return ok(res, await checklists.getType(req.user.companyId, type.id), 'Order saved');
}));

/** PUT /api/checklists/types/:id/items/:itemId */
router.put('/types/:id/items/:itemId', configure, itemValidators(true), asyncHandler(async (req, res) => {
  if (invalid(req, res)) return undefined;
  const type = await checklists.getType(req.user.companyId, req.params.id);
  if (!type) return fail(res, 'Checklist type not found', 404);
  const item = type.items.find((i) => i.id === Number(req.params.itemId));
  if (!item) return fail(res, 'Item not found', 404);
  const foreign = await firstForeignReference(req.user.companyId, { document_types: req.body.documentTypeId });
  if (foreign) return fail(res, unknownReferenceMessage(foreign), 422);

  const sets = [];
  const vals = [];
  if (req.body.label !== undefined) { sets.push('label = ?'); vals.push(req.body.label.trim()); }
  if (req.body.description !== undefined) { sets.push('description = ?'); vals.push(req.body.description || null); }
  if (req.body.isMandatory !== undefined) { sets.push('is_mandatory = ?'); vals.push(bool(req.body.isMandatory) ? 1 : 0); }
  if (req.body.documentTypeId !== undefined) { sets.push('document_type_id = ?'); vals.push(nullableId(req.body.documentTypeId)); }
  if (sets.length) await pool.query(`UPDATE checklist_type_items SET ${sets.join(', ')} WHERE id = ?`, [...vals, item.id]);
  return ok(res, await checklists.getType(req.user.companyId, type.id), 'Item updated');
}));

/** DELETE /api/checklists/types/:id/items/:itemId — retired (kept for clients that uploaded it) or deleted. */
router.delete('/types/:id/items/:itemId', configure, asyncHandler(async (req, res) => {
  const type = await checklists.getType(req.user.companyId, req.params.id);
  if (!type) return fail(res, 'Checklist type not found', 404);
  const item = type.items.find((i) => i.id === Number(req.params.itemId));
  if (!item) return fail(res, 'Item not found', 404);
  const [[used]] = await pool.query('SELECT COUNT(*) AS n FROM client_checklist_files WHERE item_id = ?', [item.id]);
  if (Number(used.n) > 0) await pool.query('UPDATE checklist_type_items SET retired_at = NOW() WHERE id = ?', [item.id]);
  else await pool.query('DELETE FROM checklist_type_items WHERE id = ?', [item.id]);
  await logAudit({ userId: req.user.id, action: 'Edit', recordType: 'checklist_type', recordId: type.id, detail: `${type.name}: removed ${item.label}`, ip: req.ip });
  return ok(res, await checklists.getType(req.user.companyId, type.id), Number(used.n) > 0
    ? `Removed — ${used.n} client(s) keep the file they uploaded for it`
    : 'Item removed');
}));

// ── Client checklists ────────────────────────────────────────────────

/** GET /api/checklists/client/:clientId */
router.get('/client/:clientId', view, asyncHandler(async (req, res) => {
  const [[client]] = await pool.query('SELECT id FROM crm_clients WHERE id = ? AND company_id = ?', [req.params.clientId, req.user.companyId]);
  if (!client) return fail(res, 'Client not found', 404);
  return ok(res, await checklists.listClientChecklists(req.user.companyId, client.id));
}));

/**
 * GET /api/checklists/client/:clientId/primary — the client's one checklist
 * with all its items (opened from the client type if it doesn't exist yet),
 * or null when the client type has no checklist.
 */
router.get('/client/:clientId/primary', view, asyncHandler(async (req, res) => {
  const [[client]] = await pool.query('SELECT id FROM crm_clients WHERE id = ? AND company_id = ?', [req.params.clientId, req.user.companyId]);
  if (!client) return fail(res, 'Client not found', 404);
  const canOpen = await access.can(req.user, 'clients', 'edit');
  const id = await profile.primaryChecklistId(req.user.companyId, client.id, canOpen ? req.user.id : null);
  return ok(res, id ? await checklists.loadChecklist(req.user.companyId, id) : null);
}));

/** POST /api/checklists/client/:clientId — { checklistTypeId }; opens the existing one if the client already has it. */
router.post('/client/:clientId', requireModuleAccess('clients', 'edit'), [body('checklistTypeId').isInt()], asyncHandler(async (req, res) => {
  if (invalid(req, res)) return undefined;
  const [[client]] = await pool.query('SELECT id, name FROM crm_clients WHERE id = ? AND company_id = ?', [req.params.clientId, req.user.companyId]);
  if (!client) return fail(res, 'Client not found', 404);
  const [[type]] = await pool.query('SELECT id, name, is_active FROM checklist_types WHERE id = ? AND company_id = ?', [req.body.checklistTypeId, req.user.companyId]);
  if (!type) return fail(res, 'Checklist type not found', 404);

  const [[existing]] = await pool.query('SELECT id FROM client_checklists WHERE client_id = ? AND checklist_type_id = ?', [client.id, type.id]);
  if (existing) return ok(res, await checklists.loadChecklist(req.user.companyId, existing.id), `${client.name} already has a ${type.name} checklist`);
  if (!type.is_active) return fail(res, `"${type.name}" is deactivated`, 409);

  const [result] = await pool.query(
    'INSERT INTO client_checklists (company_id, client_id, checklist_type_id, created_by) VALUES (?, ?, ?, ?)',
    [req.user.companyId, client.id, type.id, req.user.id]
  );
  await logAudit({ userId: req.user.id, action: 'Create', recordType: 'client', recordId: client.id, detail: `Opened ${type.name} checklist`, ip: req.ip });
  return ok(res, await checklists.loadChecklist(req.user.companyId, result.insertId), 'Checklist opened', 201);
}));

/** GET /api/checklists/:id */
router.get('/:id', view, asyncHandler(async (req, res) => {
  const checklist = await checklists.loadChecklist(req.user.companyId, req.params.id);
  if (!checklist) return fail(res, 'Checklist not found', 404);
  return ok(res, checklist);
}));

/** DELETE /api/checklists/:id — the uploaded records stay in the repository, linked to the client. */
router.delete('/:id', requireModuleAccess('clients', 'delete'), asyncHandler(async (req, res) => {
  const ctx = await checklists.checklistContext(req.user.companyId, req.params.id);
  if (!ctx) return fail(res, 'Checklist not found', 404);
  await pool.query('DELETE FROM client_checklist_files WHERE client_checklist_id = ?', [ctx.id]);
  await pool.query('DELETE FROM client_checklists WHERE id = ?', [ctx.id]);
  await logAudit({ userId: req.user.id, action: 'Delete', recordType: 'client', recordId: ctx.client_id, detail: `Removed ${ctx.type_name} checklist (records kept)`, ip: req.ip });
  return ok(res, null, 'Checklist removed — its records stay in the repository');
}));

/** POST /api/checklists/:id/items/:itemId/file — upload or replace. */
router.post('/:id/items/:itemId/file', requireModuleAccess('clients', 'edit'), upload.single('file'), asyncHandler(async (req, res) => {
  try {
    const file = await staging.fileFromRequest(req);
    if (!file) return fail(res, 'A file (or a completed uploadId) is required', 400);
    const result = await checklists.uploadItemFile({
      user: req.user, ip: req.ip, checklistId: req.params.id, itemId: req.params.itemId, file,
      requestedName: req.body.fileName, sanitize: req.body.sanitize, allowDuplicate: req.body.allowDuplicate,
    });
    if (file.uploadId) await staging.consume(file.uploadId, result.documentId);
    const checklist = await checklists.loadChecklist(req.user.companyId, req.params.id);
    return ok(res, { ...result, checklist }, result.replaced ? `Replaced — ${result.storedName}` : `Uploaded as ${result.storedName}`, result.replaced ? 200 : 201);
  } catch (err) {
    return handled(res, err);
  }
}));

/** POST /api/checklists/:id/items/:itemId/link { documentId, fileName?, sanitize? } — file an existing record under the item. */
router.post('/:id/items/:itemId/link', requireModuleAccess('clients', 'edit'), [body('documentId').isInt({ min: 1 })], asyncHandler(async (req, res) => {
  if (invalid(req, res)) return undefined;
  try {
    const result = await checklists.linkExistingDocument({
      user: req.user, ip: req.ip, checklistId: req.params.id, itemId: req.params.itemId,
      documentId: Number(req.body.documentId), requestedName: req.body.fileName, sanitize: req.body.sanitize,
    });
    return ok(res, { ...result, checklist: await checklists.loadChecklist(req.user.companyId, req.params.id) }, `${result.recordNo} filed as ${result.storedName}`);
  } catch (err) {
    return handled(res, err);
  }
}));

/** PUT /api/checklists/:id/items/:itemId/file — rename. */
router.put('/:id/items/:itemId/file', requireModuleAccess('clients', 'edit'), [body('fileName').trim().notEmpty().isLength({ max: 220 })], asyncHandler(async (req, res) => {
  if (invalid(req, res)) return undefined;
  try {
    const result = await checklists.renameItemFile({
      user: req.user, ip: req.ip, checklistId: req.params.id, itemId: req.params.itemId,
      fileName: req.body.fileName, sanitize: req.body.sanitize,
    });
    return ok(res, { ...result, checklist: await checklists.loadChecklist(req.user.companyId, req.params.id) }, `Renamed to ${result.storedName}`);
  } catch (err) {
    return handled(res, err);
  }
}));

/** DELETE /api/checklists/:id/items/:itemId/file — back to Missing. */
router.delete('/:id/items/:itemId/file', requireModuleAccess('clients', 'edit'), asyncHandler(async (req, res) => {
  try {
    const result = await checklists.removeItemFile({
      user: req.user, ip: req.ip, checklistId: req.params.id, itemId: req.params.itemId, archiveRecord: bool(req.query.archiveRecord),
    });
    return ok(res, { ...result, checklist: await checklists.loadChecklist(req.user.companyId, req.params.id) },
      result.archived ? 'Removed and moved to the recycle bin' : 'Removed from the checklist');
  } catch (err) {
    return handled(res, err);
  }
}));

module.exports = router;
