/**
 * routes/clients.routes.js
 * Clients (CRM): the organisations and people a company keeps records for.
 * Records link to a client through documents.client_id, so a client's page
 * lists every record filed under it (GET /api/documents?clientId=…).
 *
 * Module key "clients" (Settings → Feature flags can turn it off); actions:
 * view / create / edit / delete / export.
 */
const express = require('express');
const { body, validationResult } = require('express-validator');

const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { requireModuleAccess } = require('../middleware/rbac.middleware');
const { logAudit } = require('../services/audit.service');
const access = require('../services/access.service');
const { firstForeignReference, unknownReferenceMessage } = require('../utils/companyScope');
const profile = require('../services/clientProfile.service');

const router = express.Router();
router.use(authenticate);

/** Audit notes for identifiers saved despite matching another client ("warn" identifiers). */
const warningNotes = (warnings) => warnings.map((w) => `POSSIBLE DUPLICATE: ${w.identifier_name} ${w.value} also on ${w.clients.map((c) => `#${c.id} ${c.name}`).join(', ')}`);

const FIELDS = {
  clientCode: 'client_code', name: 'name', clientType: 'client_type', clientTypeId: 'client_type_id', contactPerson: 'contact_person',
  email: 'email', phone: 'phone', address: 'address', industry: 'industry', status: 'status',
  departmentId: 'department_id', accountManagerId: 'account_manager_id', notes: 'notes',
};

const validators = (partial) => [
  (partial ? body('name').optional() : body('name')).trim().notEmpty().isLength({ max: 190 }),
  body('clientType').optional().isIn(['organisation', 'individual']),
  body('clientTypeId').optional({ values: 'null' }).isInt({ min: 1 }),
  body('identifiers').optional().isArray({ max: 50 }),
  body('identifiers.*.identifierTypeId').optional().isInt({ min: 1 }),
  body('status').optional().isIn(['active', 'prospect', 'inactive']),
  body('email').optional({ values: 'falsy' }).isEmail(),
  body('clientCode').optional({ values: 'null' }).isLength({ max: 40 }),
];

/**
 * Document counts respect the caller's data scope, so a department-scoped
 * user sees how many of *their* visible records sit under each client.
 */
async function listClients(user, id) {
  const scope = await access.documentScopeClause(user);
  const docFilter = scope ? `AND ${scope.sql}` : '';
  const [rows] = await pool.query(
    `SELECT c.*, dep.name AS department_name, am.full_name AS account_manager_name, ct.name AS client_type_name,
            ${profile.SHARED_IDENTIFIER_COUNT_SQL} AS shared_identifier_count,
            (SELECT COUNT(*) FROM documents d WHERE d.client_id = c.id AND d.status NOT IN ('archived','disposed') ${docFilter}) AS document_count,
            (SELECT MAX(d.updated_at) FROM documents d WHERE d.client_id = c.id ${docFilter}) AS last_activity_at,
            (SELECT COUNT(*) FROM client_checklists cc WHERE cc.client_id = c.id) AS checklist_count,
            (SELECT COUNT(*) FROM client_checklists cc
               JOIN checklist_type_items i ON i.checklist_type_id = cc.checklist_type_id AND i.retired_at IS NULL
              WHERE cc.client_id = c.id) AS checklist_items,
            (SELECT COUNT(*) FROM client_checklists cc
               JOIN checklist_type_items i ON i.checklist_type_id = cc.checklist_type_id AND i.retired_at IS NULL
               JOIN client_checklist_files f ON f.client_checklist_id = cc.id AND f.item_id = i.id
              WHERE cc.client_id = c.id) AS checklist_available,
            (SELECT COUNT(*) FROM client_checklists cc
               JOIN checklist_type_items i ON i.checklist_type_id = cc.checklist_type_id AND i.retired_at IS NULL AND i.is_mandatory = 1
              WHERE cc.client_id = c.id) AS checklist_mandatory,
            (SELECT COUNT(*) FROM client_checklists cc
               JOIN checklist_type_items i ON i.checklist_type_id = cc.checklist_type_id AND i.retired_at IS NULL AND i.is_mandatory = 1
               JOIN client_checklist_files f ON f.client_checklist_id = cc.id AND f.item_id = i.id
              WHERE cc.client_id = c.id) AS checklist_mandatory_available,
            cb.full_name AS created_by_name
       FROM crm_clients c
       LEFT JOIN departments dep ON dep.id = c.department_id
       LEFT JOIN users am ON am.id = c.account_manager_id
       LEFT JOIN client_types ct ON ct.id = c.client_type_id
       LEFT JOIN users cb ON cb.id = c.created_by
      WHERE c.company_id = ? ${id ? 'AND c.id = ?' : ''}
      ORDER BY c.name`,
    [...(scope ? scope.params : []), ...(scope ? scope.params : []), user.companyId, ...(id ? [id] : [])]
  );
  return rows;
}

function profileError(res, err) {
  if (err instanceof profile.ClientProfileError) return fail(res, err.message, err.status, err.data);
  throw err;
}

// ── Client types & identifiers (configuration) ───────────────────────
// Registered before /:id so "config" is never read as a client id.

const configure = requireModuleAccess('clients', 'configure');

/** GET /api/clients/config — client types (with their identifiers) and identifier types. */
router.get('/config', requireModuleAccess('clients'), asyncHandler(async (req, res) => ok(res, {
  types: await profile.listTypes(req.user.companyId),
  identifierTypes: await profile.listIdentifierTypes(req.user.companyId),
})));

router.post('/config/types', configure, [body('name').trim().notEmpty().isLength({ max: 120 }), body('category').isIn(['individual', 'organisation'])], asyncHandler(async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
  try {
    const id = await profile.saveType(req.user.companyId, null, { ...req.body, userId: req.user.id });
    await logAudit({ userId: req.user.id, companyId: req.user.companyId, action: 'Create', recordType: 'client_type', recordId: id, detail: req.body.name, ip: req.ip });
    return ok(res, { id }, 'Client type added', 201);
  } catch (err) {
    return profileError(res, err);
  }
}));

router.put('/config/types/:typeId', configure, [body('category').optional().isIn(['individual', 'organisation'])], asyncHandler(async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
  try {
    await profile.saveType(req.user.companyId, Number(req.params.typeId), { ...req.body, userId: req.user.id });
    await logAudit({ userId: req.user.id, companyId: req.user.companyId, action: 'Edit', recordType: 'client_type', recordId: req.params.typeId, ip: req.ip });
    return ok(res, null, 'Client type saved');
  } catch (err) {
    return profileError(res, err);
  }
}));

router.delete('/config/types/:typeId', configure, asyncHandler(async (req, res) => {
  try {
    await profile.deleteType(req.user.companyId, Number(req.params.typeId));
    await logAudit({ userId: req.user.id, companyId: req.user.companyId, action: 'Delete', recordType: 'client_type', recordId: req.params.typeId, ip: req.ip });
    return ok(res, null, 'Client type deleted');
  } catch (err) {
    return profileError(res, err);
  }
}));

const identifierTypeValidators = [
  body('appliesTo').optional().isIn(['individual', 'organisation', 'both']),
  body('kind').optional().isIn(['text', 'phone', 'email']),
  body('uniqueness').optional().isIn(['block', 'warn', 'none']),
];

router.post('/config/identifier-types', configure, [body('name').trim().notEmpty().isLength({ max: 120 }), ...identifierTypeValidators], asyncHandler(async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
  try {
    const id = await profile.saveIdentifierType(req.user.companyId, null, req.body);
    await logAudit({ userId: req.user.id, companyId: req.user.companyId, action: 'Create', recordType: 'client_identifier_type', recordId: id, detail: req.body.name, ip: req.ip });
    return ok(res, { id }, 'Identifier added', 201);
  } catch (err) {
    return profileError(res, err);
  }
}));

router.put('/config/identifier-types/:id', configure, identifierTypeValidators, asyncHandler(async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
  try {
    await profile.saveIdentifierType(req.user.companyId, Number(req.params.id), req.body);
    await logAudit({ userId: req.user.id, companyId: req.user.companyId, action: 'Edit', recordType: 'client_identifier_type', recordId: req.params.id, ip: req.ip });
    return ok(res, null, 'Identifier saved');
  } catch (err) {
    return profileError(res, err);
  }
}));

router.delete('/config/identifier-types/:id', configure, asyncHandler(async (req, res) => {
  try {
    await profile.deleteIdentifierType(req.user.companyId, Number(req.params.id));
    await logAudit({ userId: req.user.id, companyId: req.user.companyId, action: 'Delete', recordType: 'client_identifier_type', recordId: req.params.id, ip: req.ip });
    return ok(res, null, 'Identifier deleted');
  } catch (err) {
    return profileError(res, err);
  }
}));

/**
 * POST /api/clients/identifier-check { identifiers: [{identifierTypeId, value}], excludeClientId? }
 * — other clients already holding these values (the form checks as the user types).
 */
router.post('/identifier-check', requireModuleAccess('clients'), [body('identifiers').isArray({ max: 50 })], asyncHandler(async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
  const exclude = Number(req.body.excludeClientId) || null;
  return ok(res, await profile.findMatches(req.user.companyId, req.body.identifiers, exclude));
}));

/** GET /api/clients */
router.get('/', requireModuleAccess('clients'), asyncHandler(async (req, res) => {
  await profile.ensureDefaults(req.user.companyId);
  return ok(res, await listClients(req.user));
}));

/** GET /api/clients/:id — with identifiers and the other clients sharing any of them. */
router.get('/:id', requireModuleAccess('clients'), asyncHandler(async (req, res) => {
  const [row] = await listClients(req.user, req.params.id);
  if (!row) return fail(res, 'Client not found', 404);
  return ok(res, { ...row, identifiers: await profile.clientIdentifiers(req.user.companyId, row.id) });
}));

/** The client type's category (individual / organisation), checked to be the company's own. */
async function typeCategory(companyId, clientTypeId) {
  if (!clientTypeId) return null;
  const [[t]] = await pool.query('SELECT category FROM client_types WHERE id = ? AND company_id = ?', [clientTypeId, companyId]);
  if (!t) throw new profile.ClientProfileError('Unknown client type');
  return t.category;
}

/** POST /api/clients */
router.post('/', requireModuleAccess('clients', 'create'), validators(false), asyncHandler(async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
  const foreign = await firstForeignReference(req.user.companyId, { departments: req.body.departmentId, users: req.body.accountManagerId });
  if (foreign) return fail(res, unknownReferenceMessage(foreign), 422);
  if (req.body.clientCode) {
    const [[dup]] = await pool.query('SELECT id FROM crm_clients WHERE company_id = ? AND client_code = ?', [req.user.companyId, req.body.clientCode]);
    if (dup) return fail(res, 'Another client already uses this code', 409);
  }
  let checked;
  try {
    const category = await typeCategory(req.user.companyId, req.body.clientTypeId);
    if (category) req.body.clientType = category;
    checked = await profile.validateIdentifiers(req.user.companyId, { clientTypeId: req.body.clientTypeId, identifiers: req.body.identifiers });
  } catch (err) {
    return profileError(res, err);
  }
  const cols = ['company_id', 'created_by'];
  const vals = [req.user.companyId, req.user.id];
  for (const [key, col] of Object.entries(FIELDS)) {
    if (req.body[key] !== undefined) { cols.push(col); vals.push(req.body[key] === '' ? null : req.body[key]); }
  }
  const [result] = await pool.query(`INSERT INTO crm_clients (${cols.join(', ')}) VALUES (${cols.map(() => '?').join(', ')})`, vals);
  const changes = await profile.saveIdentifiers(req.user.companyId, result.insertId, checked.rows, req.user.id);
  const opened = await profile.assignChecklists(req.user.companyId, result.insertId, req.body.clientTypeId, req.user.id);
  await logAudit({
    userId: req.user.id, companyId: req.user.companyId, action: 'Create', recordType: 'client', recordId: result.insertId, ip: req.ip,
    detail: [req.body.name, ...changes, ...opened.map((n) => `Opened ${n} checklist`), ...warningNotes(checked.warnings)].join('; '),
  });
  return ok(res, { id: result.insertId, warnings: checked.warnings, checklistsOpened: opened }, checked.warnings.length ? 'Client created — shares identifiers with other clients' : 'Client created', 201);
}));

/** PUT /api/clients/:id */
router.put('/:id', requireModuleAccess('clients', 'edit'), validators(true), asyncHandler(async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
  const [[client]] = await pool.query('SELECT id, client_type_id FROM crm_clients WHERE id = ? AND company_id = ?', [req.params.id, req.user.companyId]);
  if (!client) return fail(res, 'Client not found', 404);
  const foreign = await firstForeignReference(req.user.companyId, { departments: req.body.departmentId, users: req.body.accountManagerId });
  if (foreign) return fail(res, unknownReferenceMessage(foreign), 422);
  if (req.body.clientCode) {
    const [[dup]] = await pool.query('SELECT id FROM crm_clients WHERE company_id = ? AND client_code = ? AND id <> ?', [req.user.companyId, req.body.clientCode, client.id]);
    if (dup) return fail(res, 'Another client already uses this code', 409);
  }
  let checked = { rows: [], warnings: [] };
  try {
    const category = await typeCategory(req.user.companyId, req.body.clientTypeId);
    if (category) req.body.clientType = category;
    if (req.body.identifiers !== undefined || req.body.clientTypeId !== undefined) {
      const typeId = req.body.clientTypeId !== undefined ? req.body.clientTypeId : client.client_type_id;
      // Required identifiers are checked against what the client will hold after this save.
      const kept = (await profile.clientIdentifiers(req.user.companyId, client.id))
        .filter((k) => !(req.body.identifiers || []).some((i) => Number(i.identifierTypeId) === k.identifier_type_id))
        .map((k) => ({ identifierTypeId: k.identifier_type_id, value: k.value }));
      const validated = await profile.validateIdentifiers(req.user.companyId, {
        clientTypeId: typeId, identifiers: [...kept, ...(req.body.identifiers || [])], excludeClientId: client.id,
      });
      checked = { rows: validated.rows.filter((r) => (req.body.identifiers || []).some((i) => Number(i.identifierTypeId) === r.identifierTypeId)), warnings: validated.warnings };
    }
  } catch (err) {
    return profileError(res, err);
  }

  const sets = [];
  const vals = [];
  for (const [key, col] of Object.entries(FIELDS)) {
    if (Object.prototype.hasOwnProperty.call(req.body, key)) { sets.push(`${col} = ?`); vals.push(req.body[key] === '' ? null : req.body[key]); }
  }
  if (sets.length) await pool.query(`UPDATE crm_clients SET ${sets.join(', ')} WHERE id = ?`, [...vals, client.id]);
  const changes = await profile.saveIdentifiers(req.user.companyId, client.id, checked.rows, req.user.id);
  if (req.body.clientTypeId && Number(req.body.clientTypeId) !== client.client_type_id) {
    const opened = await profile.assignChecklists(req.user.companyId, client.id, req.body.clientTypeId, req.user.id);
    changes.push(...opened.map((n) => `Opened ${n} checklist`));
    // One checklist per client: the new type's replaces old ones that are still empty.
    const keep = await profile.primaryChecklistId(req.user.companyId, client.id, req.user.id);
    const dropped = await profile.dropEmptyOtherChecklists(req.user.companyId, client.id, keep);
    if (dropped) changes.push(`Removed ${dropped} empty checklist(s) of the previous type`);
  }
  if (!sets.length && !changes.length) return ok(res, { warnings: checked.warnings }, 'Nothing to update');
  await logAudit({
    userId: req.user.id, companyId: req.user.companyId, action: 'Edit', recordType: 'client', recordId: client.id, ip: req.ip,
    detail: [...changes, ...warningNotes(checked.warnings)].join('; ') || null,
  });
  return ok(res, { warnings: checked.warnings }, checked.warnings.length ? 'Client updated — shares identifiers with other clients' : 'Client updated');
}));

/**
 * DELETE /api/clients/:id — records stay; they are simply unlinked from the
 * client (records-integrity: a client going away never removes records).
 */
router.delete('/:id', requireModuleAccess('clients', 'delete'), asyncHandler(async (req, res) => {
  const [[client]] = await pool.query('SELECT id, name FROM crm_clients WHERE id = ? AND company_id = ?', [req.params.id, req.user.companyId]);
  if (!client) return fail(res, 'Client not found', 404);
  const [unlinked] = await pool.query('UPDATE documents SET client_id = NULL WHERE client_id = ? AND company_id = ?', [client.id, req.user.companyId]);
  await pool.query('DELETE FROM client_identifiers WHERE client_id = ?', [client.id]);
  await pool.query('DELETE f FROM client_checklist_files f JOIN client_checklists cc ON cc.id = f.client_checklist_id WHERE cc.client_id = ?', [client.id]);
  await pool.query('DELETE FROM client_checklists WHERE client_id = ?', [client.id]);
  await pool.query('DELETE FROM crm_clients WHERE id = ?', [client.id]);
  await logAudit({
    userId: req.user.id, companyId: req.user.companyId, action: 'Delete', recordType: 'client', recordId: client.id,
    detail: `${client.name} (${unlinked.affectedRows} record(s) unlinked)`, ip: req.ip,
  });
  return ok(res, { unlinked: unlinked.affectedRows }, 'Client deleted');
}));

module.exports = router;
