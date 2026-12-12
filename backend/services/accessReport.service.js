/**
 * services/accessReport.service.js
 * "Who has access to this folder / record, and why" — every active user of
 * the company with the capabilities they effectively hold on the target and
 * the reason (System Administrator, no restrictions, which grant, or why
 * they have none). Uses the same rules as acl.service.js's
 * capabilitiesFor + roleNarrowing, worked out for everyone in one pass.
 */
const { pool } = require('../config/db');
const access = require('./access.service');
const acl = require('./acl.service');

/**
 * Grant rows for a target with readable names and where they come from:
 * the target's own grants and every ancestor folder's.
 */
async function grantRows(companyId, targetType, targetId) {
  const rows = await acl.applicableAclRows(targetType, targetId);
  if (!rows.length) return [];
  const [named] = await pool.query(
    `SELECT a.id, CASE a.principal_type WHEN 'user' THEN u.full_name WHEN 'group' THEN g.name ELSE dep.name END AS principal_name,
            gb.full_name AS granted_by_name, f.path AS folder_path
       FROM document_acl a
       LEFT JOIN users u ON a.principal_type = 'user' AND u.id = a.principal_id
       LEFT JOIN \`groups\` g ON a.principal_type = 'group' AND g.id = a.principal_id
       LEFT JOIN departments dep ON a.principal_type = 'department' AND dep.id = a.principal_id
       LEFT JOIN users gb ON gb.id = a.granted_by
       LEFT JOIN folders f ON a.target_type = 'folder' AND f.id = a.target_id
      WHERE a.company_id = ? AND a.id IN (?)`,
    [companyId, rows.map((r) => r.id)]
  );
  const byId = new Map(named.map((n) => [n.id, n]));
  return rows
    .filter((r) => Number(r.company_id) === Number(companyId))
    .map((r) => {
      const n = byId.get(r.id) || {};
      const own = r.target_type === targetType && Number(r.target_id) === Number(targetId);
      return {
        ...r,
        principal_name: n.principal_name || `#${r.principal_id}`,
        granted_by_name: n.granted_by_name || null,
        source: own ? 'own' : 'inherited',
        source_path: own ? null : n.folder_path,
        capability_list: acl.rowCapabilities(r),
      };
    });
}

/** Every active user of the company with what they can do on the target, and why. */
async function effectiveAccess(companyId, targetType, targetId) {
  const [users] = await pool.query(
    `SELECT u.id, u.full_name, u.email, u.role_id, u.department_id, r.name AS role_name, dep.name AS department_name
       FROM users u JOIN roles r ON r.id = u.role_id
       LEFT JOIN departments dep ON dep.id = u.department_id
      WHERE u.company_id = ? AND u.is_active = 1
      ORDER BY u.full_name`,
    [companyId]
  );
  const [memberships] = await pool.query('SELECT group_id, user_id FROM group_members WHERE company_id = ?', [companyId]);
  const groupsOf = new Map();
  for (const m of memberships) {
    if (!groupsOf.has(m.user_id)) groupsOf.set(m.user_id, new Set());
    groupsOf.get(m.user_id).add(Number(m.group_id));
  }
  const grants = await grantRows(companyId, targetType, targetId);
  const [[doc]] = targetType === 'document'
    ? await pool.query('SELECT department_id, owner_id, created_by FROM documents WHERE id = ?', [targetId])
    : [[null]];

  const out = [];
  for (const u of users) {
    const user = { id: u.id, role: u.role_name, roleId: u.role_id, companyId };
    const base = {
      user_id: u.id, full_name: u.full_name, email: u.email, role_name: u.role_name,
      department_id: u.department_id, department_name: u.department_name,
    };
    if (u.role_name === 'System Administrator') {
      out.push({ ...base, capabilities: [...acl.CAPABILITIES], reason: 'admin', via: [] });
      continue;
    }
    // eslint-disable-next-line no-await-in-loop
    if (!await access.can(user, 'repository', 'view')) {
      out.push({ ...base, capabilities: [], reason: 'no_module', via: [] });
      continue;
    }
    // eslint-disable-next-line no-await-in-loop
    if (doc && !await access.inDataScope(user, doc)) {
      out.push({ ...base, capabilities: [], reason: 'out_of_scope', via: [] });
      continue;
    }
    let aclCaps;
    let via = [];
    let reason;
    if (!grants.length) {
      aclCaps = [...acl.CAPABILITIES];
      reason = 'open';
    } else {
      const groups = groupsOf.get(u.id) || new Set();
      const matches = grants.filter((g) => (g.principal_type === 'user' && Number(g.principal_id) === Number(u.id))
        || (g.principal_type === 'group' && groups.has(Number(g.principal_id)))
        || (g.principal_type === 'department' && u.department_id != null && Number(g.principal_id) === Number(u.department_id)));
      // The most specific grant wins, as in acl.service.js.
      const own = matches.filter((g) => g.source === 'own');
      via = own.length ? own : matches;
      const set = new Set();
      via.forEach((g) => g.capability_list.forEach((c) => set.add(c)));
      aclCaps = [...set];
      reason = via.length ? 'granted' : 'not_granted';
    }
    // eslint-disable-next-line no-await-in-loop
    const { capabilities: caps } = await acl.roleNarrowingExplained(user, aclCaps);
    // The role ceiling: what this person can never do here, whatever is granted.
    // eslint-disable-next-line no-await-in-loop
    const ceiling = await acl.roleNarrowingExplained(user, acl.CAPABILITIES);
    out.push({
      ...base,
      capabilities: caps,
      acl_capabilities: aclCaps,
      role_blocked: ceiling.blocked,
      reason,
      via: via.map((g) => ({ acl_id: g.id, principal_type: g.principal_type, principal_name: g.principal_name, source: g.source, source_path: g.source_path })),
    });
  }
  return { restricted: grants.length > 0, users: out };
}

module.exports = { grantRows, effectiveAccess };
