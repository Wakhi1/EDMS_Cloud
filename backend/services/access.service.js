/**
 * services/access.service.js
 * Everything "what may this role do" in one place, cached:
 *
 *   - module actions:  role x module -> view / create / edit / delete /
 *                      export (download) / configure  (role_module_permissions)
 *   - role scopes:     data_scope (own / department / company) and
 *                      config_scope (none / own_department / company)  (roles)
 *   - feature flags:   modules a company has turned off  (company_feature_flags)
 *
 * System Administrator always has every action, company data scope and
 * company config scope — it can never lock itself out. Feature flags still
 * apply to it (a turned-off module is off for everyone in that company).
 */
const { pool } = require('../config/db');
const { cached, invalidate } = require('./cache.service');

const ACTIONS = ['view', 'create', 'edit', 'delete', 'export', 'configure'];

/** Every module in the permission matrix, in display order. */
const MODULES = [
  { key: 'repository', label: 'Repository', group: 'Records' },
  { key: 'viewer', label: 'Document viewer', group: 'Records' },
  { key: 'versions', label: 'Versions', group: 'Records' },
  { key: 'capture', label: 'Capture & Smart Upload', group: 'Records' },
  { key: 'indexing', label: 'Record numbers', group: 'Records' },
  { key: 'clients', label: 'Clients (CRM)', group: 'Records' },
  { key: 'comments', label: 'Document comments', group: 'Records' },
  { key: 'approvals', label: 'Approvals', group: 'Work' },
  { key: 'workflow', label: 'Workflow designer', group: 'Administration' },
  { key: 'retention', label: 'Retention & disposal', group: 'Governance' },
  { key: 'audit', label: 'Audit trail', group: 'Governance' },
  { key: 'reports', label: 'Reports', group: 'Administration' },
  { key: 'permissions', label: 'Folder & document access', group: 'Security' },
  { key: 'people', label: 'People & organisation (users, groups, departments)', group: 'Security' },
  { key: 'integrations', label: 'Integrations', group: 'Administration' },
  { key: 'settings', label: 'Settings', group: 'Administration' },
  { key: 'backup', label: 'Backup', group: 'Administration' },
];

/** Modules a company can switch off. Core ones are always on. */
const TOGGLEABLE_MODULES = ['approvals', 'workflow', 'capture', 'indexing', 'retention', 'audit', 'reports', 'clients', 'comments', 'sharing', 'integrations'];

/** Users and departments are one module ("people") in the matrix. */
const MODULE_ALIASES = { users: 'people', departments: 'people' };

const TTL = 20_000;

const allActions = () => Object.fromEntries(ACTIONS.map((a) => [a, true]));
const isAdmin = (user) => user && user.role === 'System Administrator';

/** module -> { view, create, edit, delete, export, configure } for a role. */
function modulePermissions(companyId, roleId) {
  return cached(`access:mod:${companyId}:${roleId}`, TTL, async () => {
    const [rows] = await pool.query(
      'SELECT * FROM role_module_permissions WHERE company_id = ? AND role_id = ?',
      [companyId, roleId]
    );
    const map = {};
    for (const r of rows) {
      map[r.module] = {
        view: !!r.can_view, edit: !!r.can_edit, create: !!r.can_create,
        delete: !!r.can_delete, export: !!r.can_export, configure: !!r.can_configure,
      };
    }
    return map;
  });
}

/** True when the role may perform `action` in `module`. */
async function can(user, module, action = 'view') {
  if (isAdmin(user)) return true;
  const perms = await modulePermissions(user.companyId, user.roleId);
  const alias = MODULE_ALIASES[module];
  const row = (alias && perms[alias]) || perms[module];
  return Boolean(row && row[action]);
}

/** { dataScope, configScope, departmentId } for a user. */
function profile(user) {
  return cached(`access:profile:${user.id}`, TTL, async () => {
    const [[row]] = await pool.query(
      `SELECT u.department_id, r.name AS role_name, r.data_scope, r.config_scope
         FROM users u JOIN roles r ON r.id = u.role_id WHERE u.id = ?`,
      [user.id]
    );
    if (!row) return { dataScope: 'own', configScope: 'none', departmentId: null };
    if (row.role_name === 'System Administrator') {
      return { dataScope: 'company', configScope: 'company', departmentId: row.department_id };
    }
    return { dataScope: row.data_scope || 'company', configScope: row.config_scope || 'none', departmentId: row.department_id };
  });
}

/** Set of module keys turned off for a company. */
function disabledModules(companyId) {
  return cached(`access:flags:${companyId}`, TTL, async () => {
    const [rows] = await pool.query('SELECT module FROM company_feature_flags WHERE company_id = ? AND enabled = 0', [companyId]);
    return new Set(rows.map((r) => r.module));
  });
}

async function isModuleEnabled(companyId, module) {
  const key = MODULE_ALIASES[module] || module;
  if (!TOGGLEABLE_MODULES.includes(key)) return true;
  return !(await disabledModules(companyId)).has(key);
}

/**
 * SQL fragment restricting documents (alias `d`) to the user's data scope,
 * or null when the user sees the whole company.
 */
async function documentScopeClause(user, alias = 'd') {
  const p = await profile(user);
  if (p.dataScope === 'company') return null;
  if (p.dataScope === 'department' && p.departmentId) {
    // No department on a record means it belongs to all departments.
    return { sql: `(${alias}.department_id = ? OR ${alias}.department_id IS NULL OR ${alias}.owner_id = ? OR ${alias}.created_by = ?)`, params: [p.departmentId, user.id, user.id] };
  }
  return { sql: `(${alias}.owner_id = ? OR ${alias}.created_by = ?)`, params: [user.id, user.id] };
}

/** True when a document row ({department_id, owner_id, created_by}) is inside the user's data scope. */
async function inDataScope(user, doc) {
  const p = await profile(user);
  if (p.dataScope === 'company') return true;
  const mine = Number(doc.owner_id) === Number(user.id) || Number(doc.created_by) === Number(user.id);
  if (mine) return true;
  return p.dataScope === 'department' && p.departmentId != null && (doc.department_id == null || Number(doc.department_id) === Number(p.departmentId));
}

/**
 * May this user configure things belonging to `departmentId` (a user's
 * department, a department itself)? company scope: anything; own_department:
 * only their own department; none: nothing.
 */
async function canConfigureDepartment(user, departmentId) {
  if (isAdmin(user)) return true;
  const p = await profile(user);
  if (p.configScope === 'company') return true;
  if (p.configScope === 'own_department') return departmentId != null && Number(departmentId) === Number(p.departmentId);
  return false;
}

/** Everything the app needs to shape its UI for this user. */
async function summary(user) {
  const [perms, p, disabled] = await Promise.all([modulePermissions(user.companyId, user.roleId), profile(user), disabledModules(user.companyId)]);
  const modules = {};
  for (const m of MODULES) {
    const enabled = !TOGGLEABLE_MODULES.includes(m.key) || !disabled.has(m.key);
    const actions = isAdmin(user) ? allActions() : { ...Object.fromEntries(ACTIONS.map((a) => [a, false])), ...(perms[m.key] || {}) };
    modules[m.key] = { ...actions, enabled };
  }
  return {
    role: user.role,
    dataScope: p.dataScope,
    configScope: p.configScope,
    departmentId: p.departmentId,
    modules,
    disabledModules: [...disabled],
  };
}

/** Call after changing role permissions, role scopes, a user's role/department, or feature flags. */
function invalidateAccess() {
  invalidate('access:');
}

module.exports = {
  ACTIONS, MODULES, TOGGLEABLE_MODULES, MODULE_ALIASES,
  isAdmin, can, profile, modulePermissions, disabledModules, isModuleEnabled,
  documentScopeClause, inDataScope, canConfigureDepartment, summary, invalidateAccess,
};
