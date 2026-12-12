/**
 * services/acl.service.js
 * Enforces the per-folder/per-document ACL (document_acl) that
 * routes/permissions.routes.js lets a System Administrator grant/revoke —
 * previously write-only, never consulted by any route that actually lists
 * or serves folder/document data.
 *
 * Default-allow, ACL-narrows-role: callers must already pass the coarse
 * role x module gate (requireModuleAccess) — this only narrows further,
 * and only for targets that actually have an applicable ACL row somewhere
 * in their chain. A folder/document with zero ACL rows (its own, or any
 * ancestor folder's) stays visible to anyone with role access, matching
 * pre-enforcement behaviour.
 */
const { pool } = require('../config/db');
const access = require('./access.service');

const LEVEL_RANK = { view: 1, comment: 2, edit: 3, approve: 4, full_control: 5, custom: 0 };

/**
 * Granular abilities a grant can carry. A grant with an explicit
 * `capabilities` list allows exactly those; an older grant (capabilities
 * NULL) allows what its permission_level always implied.
 */
const CAPABILITIES = ['view', 'preview', 'download', 'print', 'comment', 'edit', 'upload_version', 'move', 'delete', 'share', 'approve', 'manage_access'];

const LEVEL_CAPS = (() => {
  const view = ['view', 'preview', 'download', 'print'];
  const comment = [...view, 'comment'];
  const edit = [...comment, 'edit', 'upload_version', 'move'];
  const approve = [...edit, 'approve'];
  const full = [...approve, 'delete', 'share', 'manage_access'];
  return { view, comment, edit, approve, full_control: full, custom: [] };
})();

/** Old level names callers still pass map onto capabilities. */
const NEED_ALIASES = { full_control: 'manage_access' };

function rowCapabilities(row) {
  if (row.capabilities) {
    const caps = String(row.capabilities).split(',').map((c) => c.trim()).filter((c) => CAPABILITIES.includes(c));
    // Anything granted implies seeing the record at all.
    if (caps.length && !caps.includes('view')) caps.push('view');
    return caps;
  }
  return LEVEL_CAPS[row.permission_level] || [];
}

async function groupIdsFor(userId) {
  const [rows] = await pool.query('SELECT group_id FROM group_members WHERE user_id = ?', [userId]);
  return rows.map((r) => r.group_id);
}

/**
 * Who a user is, for matching grants: themselves, their groups and their
 * department. Returns a predicate over document_acl rows.
 */
async function principalMatcher(userId) {
  const [groupIds, [[u]]] = await Promise.all([
    groupIdsFor(userId),
    pool.query('SELECT department_id FROM users WHERE id = ?', [userId]),
  ]);
  const departmentId = u ? u.department_id : null;
  return (r) => (r.principal_type === 'user' && Number(r.principal_id) === Number(userId))
    || (r.principal_type === 'group' && groupIds.includes(Number(r.principal_id)))
    || (r.principal_type === 'department' && departmentId != null && Number(r.principal_id) === Number(departmentId));
}

/** A folder's own id plus every ancestor's, via the materialised `path` column. */
async function folderChainIds(folderId) {
  const [[folder]] = await pool.query('SELECT id, path, company_id FROM folders WHERE id = ?', [folderId]);
  if (!folder) return [];
  // Same company only: paths aren't unique across organisations, so another
  // company's "Finance" must not count as an ancestor of this "Finance / X".
  const [ancestors] = await pool.query(
    `SELECT id FROM folders WHERE company_id = ? AND ? LIKE CONCAT(path, ' / %')`,
    [folder.company_id, folder.path]
  );
  return [folder.id, ...ancestors.map((a) => a.id)];
}

/** Every document_acl row that could apply to this target: its own, plus (for a document) its folder chain's. */
async function applicableAclRows(targetType, targetId) {
  if (targetType === 'folder') {
    const chain = await folderChainIds(targetId);
    if (!chain.length) return [];
    const [rows] = await pool.query(
      `SELECT * FROM document_acl WHERE target_type = 'folder' AND target_id IN (?)`,
      [chain]
    );
    return rows;
  }

  const [[doc]] = await pool.query('SELECT folder_id FROM documents WHERE id = ?', [targetId]);
  const folderChain = doc ? await folderChainIds(doc.folder_id) : [];
  const [rows] = await pool.query(
    `SELECT * FROM document_acl
     WHERE (target_type = 'document' AND target_id = ?)
        OR (target_type = 'folder' AND target_id IN (?))`,
    [targetId, folderChain.length ? folderChain : [0]]
  );
  return rows;
}

const TARGET_TABLES = { document: 'documents', folder: 'folders' };

/** True when the target exists and belongs to the same company as the user. */
async function inUsersCompany(userId, targetType, targetId) {
  const table = TARGET_TABLES[targetType];
  if (!table) return false;
  const [[row]] = await pool.query(
    `SELECT 1 AS ok FROM ${table} t JOIN users u ON u.company_id = t.company_id WHERE t.id = ? AND u.id = ?`,
    [targetId, userId]
  );
  return Boolean(row);
}

/**
 * Does this user meet at least `minLevel` on this target? A target in
 * another company is never accessible — not even to a System Administrator,
 * whose bypass covers ACLs within their own company only. Otherwise System
 * Administrator always passes (never locked out of records it administers/
 * audits). Does NOT check role/module access — that's still
 * requireModuleAccess()'s job upstream of this.
 */
async function hasAccess(userId, userRole, targetType, targetId, need = 'view') {
  const caps = await capabilitiesFor({ id: userId, role: userRole }, targetType, targetId);
  return caps.includes(NEED_ALIASES[need] || need);
}

/**
 * Every capability this user has on a folder/document, from the ACL alone
 * (role module actions are combined in on top by effectiveCapabilities).
 * Empty when the target is in another company or outside the user's data
 * scope.
 */
async function capabilitiesFor(user, targetType, targetId) {
  if (!await inUsersCompany(user.id, targetType, targetId)) return [];
  if (user.role === 'System Administrator') return [...CAPABILITIES];

  if (targetType === 'document') {
    const [[doc]] = await pool.query('SELECT department_id, owner_id, created_by FROM documents WHERE id = ?', [targetId]);
    if (!doc || !await access.inDataScope(user, doc)) return [];
  }

  const rows = await applicableAclRows(targetType, targetId);
  if (!rows.length) return [...CAPABILITIES];

  const matches = await principalMatcher(user.id);
  const mine = rows.filter(matches);
  // The most specific grant wins: a grant on the document itself replaces
  // whatever the user inherits from its folders, so a record can be locked
  // down (e.g. view without download) inside a folder they fully control.
  const own = mine.filter((r) => r.target_type === targetType && Number(r.target_id) === Number(targetId));
  const caps = new Set();
  for (const r of (own.length ? own : mine)) rowCapabilities(r).forEach((c) => caps.add(c));
  return [...caps];
}

/**
 * ACL capabilities narrowed by what the role may do in its modules and by
 * the company's feature flags — the list the app uses to show or hide
 * actions on a record. `user` needs id, role, roleId, companyId.
 */
async function effectiveCapabilities(user, documentId) {
  return roleNarrowing(user, await capabilitiesFor(user, 'document', documentId));
}

/** Narrows ACL capabilities by the role's module actions and the company's feature flags. */
async function roleNarrowing(user, aclCaps) {
  return (await roleNarrowingExplained(user, aclCaps)).capabilities;
}

/**
 * Role permissions are the ceiling; record and folder grants decide access
 * within it. Returns what is left and, for each capability the role (or a
 * module switched off) takes away, the rule that does it — so the access
 * screens can say "Download: blocked by role Data Clerk (Repository →
 * Export)" instead of showing two sets of permissions that seem to disagree.
 */
async function roleNarrowingExplained(user, aclCaps) {
  const caps = new Set(aclCaps);
  const blocked = {};
  if (!caps.size) return { capabilities: [], blocked };
  const [canEdit, canDelete, canExport, canCommentRole, commentsOn, sharingOn, canVersion, canPerm] = await Promise.all([
    access.can(user, 'repository', 'edit'),
    access.can(user, 'repository', 'delete'),
    access.can(user, 'repository', 'export'),
    access.can(user, 'comments', 'create'),
    access.isModuleEnabled(user.companyId, 'comments'),
    access.isModuleEnabled(user.companyId, 'sharing'),
    access.can(user, 'versions', 'create'),
    access.can(user, 'permissions', 'edit'),
  ]);
  const drop = (c, keep, rule) => {
    if (keep || !caps.has(c)) return;
    caps.delete(c);
    blocked[c] = rule;
  };
  const role = { kind: 'role', role: user.role };
  drop('edit', canEdit, { ...role, module: 'repository', action: 'edit' });
  drop('move', canEdit, { ...role, module: 'repository', action: 'edit' });
  drop('delete', canDelete, { ...role, module: 'repository', action: 'delete' });
  drop('download', canExport, { ...role, module: 'repository', action: 'export' });
  drop('print', canExport, { ...role, module: 'repository', action: 'export' });
  drop('comment', canCommentRole && commentsOn, commentsOn ? { ...role, module: 'comments', action: 'create' } : { kind: 'feature', module: 'comments' });
  drop('share', canEdit && sharingOn, sharingOn ? { ...role, module: 'repository', action: 'edit' } : { kind: 'feature', module: 'sharing' });
  drop('upload_version', canVersion, { ...role, module: 'versions', action: 'create' });
  drop('manage_access', canPerm, { ...role, module: 'permissions', action: 'edit' });
  return { capabilities: CAPABILITIES.filter((c) => caps.has(c)), blocked };
}

/**
 * Filters a list of rows (each with an `idField` holding the target's id)
 * down to what the user can view: first to the user's own company (one
 * query), then — except for System Administrator — through the ACLs.
 */
async function filterAccessible(userId, userRole, targetType, rows, idField = 'id') {
  if (!rows.length) return rows;
  const table = TARGET_TABLES[targetType];
  const [own] = await pool.query(
    `SELECT t.id FROM ${table} t JOIN users u ON u.company_id = t.company_id WHERE u.id = ? AND t.id IN (?)`,
    [userId, rows.map((r) => r[idField])]
  );
  const ownIds = new Set(own.map((r) => r.id));
  const inCompany = rows.filter((r) => ownIds.has(r[idField]));
  if (userRole === 'System Administrator') return inCompany;

  if (targetType === 'document') {
    // Bulk: a fixed handful of queries instead of several per row.
    const [[u]] = await pool.query('SELECT id, company_id, role_id FROM users WHERE id = ?', [userId]);
    if (!u) return [];
    const allowedIds = await accessibleDocumentIds({ id: u.id, role: userRole, roleId: u.role_id, companyId: u.company_id });
    return allowedIds ? inCompany.filter((r) => allowedIds.has(r[idField])) : inCompany;
  }

  const allowed = await Promise.all(
    inCompany.map((row) => hasAccess(userId, userRole, targetType, row[idField], 'view'))
  );
  return inCompany.filter((_, i) => allowed[i]);
}

/**
 * Bulk form of hasAccess() for every document in a company at once — the
 * same rules, but a fixed handful of queries instead of several per
 * document, so aggregate views (Dashboard insights, Reports) can count only
 * what this user may see without querying per row.
 *
 * Returns null when nothing is restricted for this user (System
 * Administrator, or no ACL rows in the company) — callers then skip the
 * filter entirely — otherwise the Set of viewable document ids.
 */
async function accessibleDocumentIds(user) {
  if (user.role === 'System Administrator') return null;
  const [[acl], scope] = await Promise.all([
    pool.query(
      'SELECT target_type, target_id, principal_type, principal_id, permission_level, capabilities FROM document_acl WHERE company_id = ?',
      [user.companyId]
    ),
    access.documentScopeClause(user),
  ]);
  if (!acl.length && !scope) return null;

  const [[folders], [docs], matches] = await Promise.all([
    pool.query('SELECT id, path FROM folders WHERE company_id = ?', [user.companyId]),
    pool.query(
      `SELECT d.id, d.folder_id FROM documents d WHERE d.company_id = ?${scope ? ` AND ${scope.sql}` : ''}`,
      [user.companyId, ...(scope ? scope.params : [])]
    ),
    principalMatcher(user.id),
  ]);
  if (!acl.length) return new Set(docs.map((d) => d.id));

  const rowsByTarget = new Map();
  for (const r of acl) {
    const key = `${r.target_type}:${r.target_id}`;
    if (!rowsByTarget.has(key)) rowsByTarget.set(key, []);
    rowsByTarget.get(key).push(r);
  }
  const grants = (r) => matches(r) && rowCapabilities(r).includes('view');

  // A folder's chain is itself plus every folder whose path is a prefix of
  // its own (same `path LIKE CONCAT(ancestor.path, ' / %')` rule as folderChainIds).
  const folderRows = new Map();
  for (const f of folders) {
    const rows = [];
    for (const a of folders) {
      if (a.id === f.id || f.path.startsWith(`${a.path} / `)) rows.push(...(rowsByTarget.get(`folder:${a.id}`) || []));
    }
    folderRows.set(f.id, rows);
  }

  const allowed = new Set();
  for (const d of docs) {
    const rows = [...(rowsByTarget.get(`document:${d.id}`) || []), ...(folderRows.get(d.folder_id) || [])];
    if (!rows.length || rows.some(grants)) allowed.add(d.id);
  }
  return allowed;
}

module.exports = {
  LEVEL_RANK, CAPABILITIES, LEVEL_CAPS, rowCapabilities, hasAccess, capabilitiesFor, effectiveCapabilities, filterAccessible, accessibleDocumentIds,
  applicableAclRows, folderChainIds, roleNarrowing, roleNarrowingExplained,
};
