/**
 * utils/companyScope.js
 * Multi-tenant guard for ids that arrive in a request (a folder to file
 * into, a role to assign, a department to link…): every company-owned
 * table carries company_id, and a caller may only reference rows of their
 * own company. Routes call ownsAll() before writing such an id anywhere.
 */
const { pool } = require('../config/db');

// Only tables that carry company_id — the table name is interpolated, so it
// must come from this list, never from request input.
const COMPANY_TABLES = new Set([
  'access_requests', 'api_keys', 'capture_batches', 'departments', 'documents', 'document_acl',
  'document_share_links', 'document_types', 'document_versions', 'document_workflow_instances', 'folders',
  'groups', 'record_indexes', 'report_templates', 'retention_classes', 'roles', 'users', 'watermark_templates',
  'workflows', 'workflow_approvals', 'workflow_steps', 'crm_clients', 'document_comments',
]);

/**
 * True when every non-empty id in [ids] is a row of [table] in [companyId].
 * null/undefined/'' ids are ignored, so optional fields pass when unset.
 */
async function ownsAll(companyId, table, ids) {
  if (!COMPANY_TABLES.has(table)) throw new Error(`ownsAll: ${table} is not a company-owned table`);
  const wanted = [...new Set((Array.isArray(ids) ? ids : [ids]).filter((id) => id !== null && id !== undefined && id !== '').map(Number))];
  if (!wanted.length) return true;
  if (wanted.some((id) => !Number.isInteger(id))) return false;
  const [[row]] = await pool.query(`SELECT COUNT(*) AS n FROM \`${table}\` WHERE company_id = ? AND id IN (?)`, [companyId, wanted]);
  return Number(row.n) === wanted.length;
}

/**
 * Checks several references at once: { folders: id, document_types: id, … }.
 * Resolves to the first table whose id isn't the caller's, or null when all are.
 */
async function firstForeignReference(companyId, refs) {
  for (const [table, ids] of Object.entries(refs)) {
    // eslint-disable-next-line no-await-in-loop
    if (!await ownsAll(companyId, table, ids)) return table;
  }
  return null;
}

const LABELS = {
  folders: 'folder', document_types: 'document type', departments: 'department', retention_classes: 'retention class',
  documents: 'record', roles: 'role', users: 'user', workflows: 'workflow', groups: 'group', crm_clients: 'client',
};

/** "Unknown retention class" etc. for the table firstForeignReference() named. */
function unknownReferenceMessage(table) {
  return `Unknown ${LABELS[table] || table.replace(/_/g, ' ')}`;
}

module.exports = { ownsAll, firstForeignReference, unknownReferenceMessage };
