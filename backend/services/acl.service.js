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

const LEVEL_RANK = { view: 1, comment: 2, edit: 3, approve: 4, full_control: 5 };

async function groupIdsFor(userId) {
  const [rows] = await pool.query('SELECT group_id FROM group_members WHERE user_id = ?', [userId]);
  return rows.map((r) => r.group_id);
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
async function hasAccess(userId, userRole, targetType, targetId, minLevel = 'view') {
  if (!await inUsersCompany(userId, targetType, targetId)) return false;
  if (userRole === 'System Administrator') return true;

  const rows = await applicableAclRows(targetType, targetId);
  if (!rows.length) return true;

  const groupIds = await groupIdsFor(userId);
  const minRank = LEVEL_RANK[minLevel];
  return rows.some((r) => {
    const isPrincipal = (r.principal_type === 'user' && r.principal_id === userId)
      || (r.principal_type === 'group' && groupIds.includes(r.principal_id));
    return isPrincipal && LEVEL_RANK[r.permission_level] >= minRank;
  });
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
  const [acl] = await pool.query(
    'SELECT target_type, target_id, principal_type, principal_id, permission_level FROM document_acl WHERE company_id = ?',
    [user.companyId]
  );
  if (!acl.length) return null;

  const [[folders], [docs], groupIds] = await Promise.all([
    pool.query('SELECT id, path FROM folders WHERE company_id = ?', [user.companyId]),
    pool.query('SELECT id, folder_id FROM documents WHERE company_id = ?', [user.companyId]),
    groupIdsFor(user.id),
  ]);

  const rowsByTarget = new Map();
  for (const r of acl) {
    const key = `${r.target_type}:${r.target_id}`;
    if (!rowsByTarget.has(key)) rowsByTarget.set(key, []);
    rowsByTarget.get(key).push(r);
  }
  const grants = (r) => ((r.principal_type === 'user' && r.principal_id === user.id)
    || (r.principal_type === 'group' && groupIds.includes(r.principal_id))) && LEVEL_RANK[r.permission_level] >= LEVEL_RANK.view;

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

module.exports = { LEVEL_RANK, hasAccess, filterAccessible, accessibleDocumentIds };
