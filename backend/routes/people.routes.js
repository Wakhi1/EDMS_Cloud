/**
 * routes/people.routes.js
 * GET /api/people/graph — everything the People & organisation
 * relationship map draws in one request: departments, users, groups,
 * roles, clients, and the links between them (user→department,
 * user→group, user→role, client→department, client→account manager), with
 * record counts per entity limited to the caller's data scope.
 */
const express = require('express');

const { pool } = require('../config/db');
const { ok } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { requireModuleAccess } = require('../middleware/rbac.middleware');
const access = require('../services/access.service');
const { cached } = require('../services/cache.service');

const router = express.Router();
router.use(authenticate);

router.get('/graph', requireModuleAccess('people'), asyncHandler(async (req, res) => {
  const cid = req.user.companyId;
  const scope = await access.documentScopeClause(req.user);
  const clientsOn = await access.isModuleEnabled(cid, 'clients') && await access.can(req.user, 'clients', 'view');
  const graph = await cached(`dash:${cid}:graph:${req.user.id}`, 15_000, async () => {
    const docWhere = `d.company_id = ? AND d.status NOT IN ('archived','disposed')${scope ? ` AND ${scope.sql}` : ''}`;
    const docParams = [cid, ...(scope ? scope.params : [])];
    const [[departments], [users], [groups], [members], [roles], [byDept], [byOwner], clients, byClient] = await Promise.all([
      pool.query('SELECT id, name, description, is_active FROM departments WHERE company_id = ? ORDER BY name', [cid]),
      pool.query('SELECT id, full_name, email, department_id, role_id, is_active, last_login_at FROM users WHERE company_id = ? ORDER BY full_name', [cid]),
      pool.query('SELECT id, name, description FROM groups WHERE company_id = ? ORDER BY name', [cid]),
      pool.query('SELECT group_id, user_id FROM group_members WHERE company_id = ?', [cid]),
      pool.query('SELECT id, name, data_scope, config_scope FROM roles WHERE company_id = ? ORDER BY name', [cid]),
      pool.query(`SELECT d.department_id AS id, COUNT(*) AS n FROM documents d WHERE ${docWhere} GROUP BY d.department_id`, docParams),
      pool.query(`SELECT d.owner_id AS id, COUNT(*) AS n FROM documents d WHERE ${docWhere} GROUP BY d.owner_id`, docParams),
      clientsOn
        ? pool.query('SELECT id, name, client_type, status, department_id, account_manager_id FROM crm_clients WHERE company_id = ? ORDER BY name', [cid]).then((r) => r[0])
        : Promise.resolve([]),
      clientsOn
        ? pool.query(`SELECT d.client_id AS id, COUNT(*) AS n FROM documents d WHERE ${docWhere} AND d.client_id IS NOT NULL GROUP BY d.client_id`, docParams).then((r) => r[0])
        : Promise.resolve([]),
    ]);
    const count = (rows) => Object.fromEntries(rows.filter((r) => r.id != null).map((r) => [r.id, Number(r.n)]));
    const deptDocs = count(byDept);
    const ownerDocs = count(byOwner);
    const clientDocs = count(byClient);
    return {
      departments: departments.map((d) => ({ ...d, document_count: deptDocs[d.id] || 0, user_count: users.filter((u) => u.department_id === d.id).length })),
      users: users.map((u) => ({ ...u, document_count: ownerDocs[u.id] || 0, group_ids: members.filter((m) => m.user_id === u.id).map((m) => m.group_id) })),
      groups: groups.map((g) => ({ ...g, member_ids: members.filter((m) => m.group_id === g.id).map((m) => m.user_id) })),
      roles,
      clients: clients.map((c) => ({ ...c, document_count: clientDocs[c.id] || 0 })),
    };
  });
  return ok(res, graph);
}));

module.exports = router;
