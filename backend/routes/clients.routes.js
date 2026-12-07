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

const router = express.Router();
router.use(authenticate);

const FIELDS = {
  clientCode: 'client_code', name: 'name', clientType: 'client_type', contactPerson: 'contact_person',
  email: 'email', phone: 'phone', address: 'address', industry: 'industry', status: 'status',
  departmentId: 'department_id', accountManagerId: 'account_manager_id', notes: 'notes',
};

const validators = (partial) => [
  (partial ? body('name').optional() : body('name')).trim().notEmpty().isLength({ max: 190 }),
  body('clientType').optional().isIn(['organisation', 'individual']),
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
    `SELECT c.*, dep.name AS department_name, am.full_name AS account_manager_name,
            (SELECT COUNT(*) FROM documents d WHERE d.client_id = c.id AND d.status NOT IN ('archived','disposed') ${docFilter}) AS document_count,
            (SELECT MAX(d.updated_at) FROM documents d WHERE d.client_id = c.id ${docFilter}) AS last_activity_at
       FROM crm_clients c
       LEFT JOIN departments dep ON dep.id = c.department_id
       LEFT JOIN users am ON am.id = c.account_manager_id
      WHERE c.company_id = ? ${id ? 'AND c.id = ?' : ''}
      ORDER BY c.name`,
    [...(scope ? scope.params : []), ...(scope ? scope.params : []), user.companyId, ...(id ? [id] : [])]
  );
  return rows;
}

/** GET /api/clients */
router.get('/', requireModuleAccess('clients'), asyncHandler(async (req, res) => ok(res, await listClients(req.user))));

/** GET /api/clients/:id */
router.get('/:id', requireModuleAccess('clients'), asyncHandler(async (req, res) => {
  const [row] = await listClients(req.user, req.params.id);
  if (!row) return fail(res, 'Client not found', 404);
  return ok(res, row);
}));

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

  const cols = ['company_id', 'created_by'];
  const vals = [req.user.companyId, req.user.id];
  for (const [key, col] of Object.entries(FIELDS)) {
    if (req.body[key] !== undefined) { cols.push(col); vals.push(req.body[key] === '' ? null : req.body[key]); }
  }
  const [result] = await pool.query(`INSERT INTO crm_clients (${cols.join(', ')}) VALUES (${cols.map(() => '?').join(', ')})`, vals);
  await logAudit({ userId: req.user.id, companyId: req.user.companyId, action: 'Create', recordType: 'client', recordId: result.insertId, detail: req.body.name, ip: req.ip });
  return ok(res, { id: result.insertId }, 'Client created', 201);
}));

/** PUT /api/clients/:id */
router.put('/:id', requireModuleAccess('clients', 'edit'), validators(true), asyncHandler(async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
  const [[client]] = await pool.query('SELECT id FROM crm_clients WHERE id = ? AND company_id = ?', [req.params.id, req.user.companyId]);
  if (!client) return fail(res, 'Client not found', 404);
  const foreign = await firstForeignReference(req.user.companyId, { departments: req.body.departmentId, users: req.body.accountManagerId });
  if (foreign) return fail(res, unknownReferenceMessage(foreign), 422);
  if (req.body.clientCode) {
    const [[dup]] = await pool.query('SELECT id FROM crm_clients WHERE company_id = ? AND client_code = ? AND id <> ?', [req.user.companyId, req.body.clientCode, client.id]);
    if (dup) return fail(res, 'Another client already uses this code', 409);
  }

  const sets = [];
  const vals = [];
  for (const [key, col] of Object.entries(FIELDS)) {
    if (Object.prototype.hasOwnProperty.call(req.body, key)) { sets.push(`${col} = ?`); vals.push(req.body[key] === '' ? null : req.body[key]); }
  }
  if (!sets.length) return ok(res, null, 'Nothing to update');
  await pool.query(`UPDATE crm_clients SET ${sets.join(', ')} WHERE id = ?`, [...vals, client.id]);
  await logAudit({ userId: req.user.id, companyId: req.user.companyId, action: 'Edit', recordType: 'client', recordId: client.id, ip: req.ip });
  return ok(res, null, 'Client updated');
}));

/**
 * DELETE /api/clients/:id — records stay; they are simply unlinked from the
 * client (records-integrity: a client going away never removes records).
 */
router.delete('/:id', requireModuleAccess('clients', 'delete'), asyncHandler(async (req, res) => {
  const [[client]] = await pool.query('SELECT id, name FROM crm_clients WHERE id = ? AND company_id = ?', [req.params.id, req.user.companyId]);
  if (!client) return fail(res, 'Client not found', 404);
  const [unlinked] = await pool.query('UPDATE documents SET client_id = NULL WHERE client_id = ? AND company_id = ?', [client.id, req.user.companyId]);
  await pool.query('DELETE FROM crm_clients WHERE id = ?', [client.id]);
  await logAudit({
    userId: req.user.id, companyId: req.user.companyId, action: 'Delete', recordType: 'client', recordId: client.id,
    detail: `${client.name} (${unlinked.affectedRows} record(s) unlinked)`, ip: req.ip,
  });
  return ok(res, { unlinked: unlinked.affectedRows }, 'Client deleted');
}));

module.exports = router;
