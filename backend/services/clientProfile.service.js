/**
 * services/clientProfile.service.js
 * Client types (Individual, Company, Church, Agent, ...) and client
 * identifiers (National ID, Passport, Tax ID, Registration no., Phone, ...)
 * used to spot fraud: the same identifier turning up on two clients.
 *
 * Each identifier type says what happens when a value is already on
 * another client of the company:
 *   block — the save is refused (a National ID belongs to one person)
 *   warn  — the save goes through, and both clients are flagged
 *   none  — no check
 * Values are compared normalised (see normalize), so formatting
 * differences ("12-345 678" vs "12345678") don't hide a match.
 *
 * Each company gets a starter set of types and identifiers the first time
 * it opens Clients (ensureDefaults); admins change them in Clients → Client
 * types & identifiers.
 */
const { pool } = require('../config/db');

class ClientProfileError extends Error {
  constructor(message, status = 422, data = undefined) {
    super(message);
    this.status = status;
    this.data = data;
  }
}

const DEFAULT_IDENTIFIERS = [
  { name: 'National ID', applies_to: 'individual', kind: 'text', uniqueness: 'block', hint: 'As printed on the ID card' },
  { name: 'Passport no.', applies_to: 'individual', kind: 'text', uniqueness: 'block' },
  { name: 'Tax ID (TIN)', applies_to: 'both', kind: 'text', uniqueness: 'block' },
  { name: 'Registration no.', applies_to: 'organisation', kind: 'text', uniqueness: 'block', hint: 'Company, church, NGO or trust registration number' },
  { name: 'Phone', applies_to: 'both', kind: 'phone', uniqueness: 'warn' },
  { name: 'Email', applies_to: 'both', kind: 'email', uniqueness: 'warn' },
  { name: 'Bank account no.', applies_to: 'both', kind: 'text', uniqueness: 'warn' },
];

const DEFAULT_TYPES = [
  { name: 'Individual', category: 'individual', required: ['National ID'], optional: ['Passport no.', 'Tax ID (TIN)', 'Phone', 'Email', 'Bank account no.'] },
  { name: 'Company', category: 'organisation', required: ['Registration no.'], optional: ['Tax ID (TIN)', 'Phone', 'Email', 'Bank account no.'] },
  { name: 'Church', category: 'organisation', required: ['Registration no.'], optional: ['Tax ID (TIN)', 'Phone', 'Email', 'Bank account no.'] },
  { name: 'Agent', category: 'individual', required: ['National ID'], optional: ['Tax ID (TIN)', 'Phone', 'Email', 'Bank account no.'] },
  { name: 'NGO / Non-profit', category: 'organisation', required: ['Registration no.'], optional: ['Tax ID (TIN)', 'Phone', 'Email', 'Bank account no.'] },
  { name: 'Government entity', category: 'organisation', required: [], optional: ['Tax ID (TIN)', 'Phone', 'Email'] },
  { name: 'Partnership', category: 'organisation', required: ['Registration no.'], optional: ['Tax ID (TIN)', 'Phone', 'Email', 'Bank account no.'] },
  { name: 'Trust', category: 'organisation', required: ['Registration no.'], optional: ['Tax ID (TIN)', 'Phone', 'Email', 'Bank account no.'] },
  { name: 'Sole proprietor', category: 'individual', required: ['National ID'], optional: ['Registration no.', 'Tax ID (TIN)', 'Phone', 'Email', 'Bank account no.'] },
];

/** The comparable form of a value: emails lower-cased, phones digits only, the rest upper-case alphanumerics. */
function normalize(value, kind = 'text') {
  const v = String(value == null ? '' : value).trim();
  if (kind === 'email') return v.toLowerCase();
  if (kind === 'phone') {
    const digits = v.replace(/\D/g, '');
    // Compare national numbers: drop a leading international/trunk prefix difference.
    return digits.length > 9 ? digits.slice(-9) : digits;
  }
  return v.toUpperCase().replace(/[^\p{L}\p{N}]/gu, '');
}

const seeded = new Set();

/** Creates the starter types and identifiers for a company that has none. */
async function ensureDefaults(companyId) {
  if (seeded.has(companyId)) return;
  const [[{ n }]] = await pool.query('SELECT COUNT(*) AS n FROM client_types WHERE company_id = ?', [companyId]);
  if (n === 0) {
    const ids = {};
    for (const [i, t] of DEFAULT_IDENTIFIERS.entries()) {
      // eslint-disable-next-line no-await-in-loop
      await pool.query(
        `INSERT IGNORE INTO client_identifier_types (company_id, name, applies_to, kind, uniqueness, hint, sort_order)
         VALUES (?, ?, ?, ?, ?, ?, ?)`,
        [companyId, t.name, t.applies_to, t.kind, t.uniqueness, t.hint || null, i]
      );
      // eslint-disable-next-line no-await-in-loop
      const [[row]] = await pool.query('SELECT id FROM client_identifier_types WHERE company_id = ? AND name = ?', [companyId, t.name]);
      ids[t.name] = row.id;
    }
    for (const [i, t] of DEFAULT_TYPES.entries()) {
      // eslint-disable-next-line no-await-in-loop
      const [r] = await pool.query('INSERT IGNORE INTO client_types (company_id, name, category, sort_order) VALUES (?, ?, ?, ?)', [companyId, t.name, t.category, i]);
      if (!r.insertId) continue; // eslint-disable-line no-continue
      const links = [...t.required.map((name) => [ids[name], 1]), ...t.optional.map((name) => [ids[name], 0])];
      // eslint-disable-next-line no-await-in-loop
      if (links.length) await pool.query('INSERT IGNORE INTO client_type_identifiers (client_type_id, identifier_type_id, is_required) VALUES ?', [links.map(([id, req]) => [r.insertId, id, req])]);
    }
    // Existing clients: Company / Individual from their category.
    await pool.query(
      `UPDATE crm_clients c JOIN client_types t ON t.company_id = c.company_id
          AND t.name = IF(c.client_type = 'individual', 'Individual', 'Company')
          SET c.client_type_id = t.id
        WHERE c.company_id = ? AND c.client_type_id IS NULL`,
      [companyId]
    );
  }
  seeded.add(companyId);
}

// ── Configuration ────────────────────────────────────────────────────

async function listIdentifierTypes(companyId, { includeInactive = true } = {}) {
  await ensureDefaults(companyId);
  const [rows] = await pool.query(
    `SELECT t.*, (SELECT COUNT(*) FROM client_identifiers ci WHERE ci.identifier_type_id = t.id) AS value_count
       FROM client_identifier_types t WHERE t.company_id = ? ${includeInactive ? '' : 'AND t.is_active = 1'}
      ORDER BY t.sort_order, t.name`,
    [companyId]
  );
  return rows.map((r) => ({ ...r, is_active: Boolean(r.is_active) }));
}

async function listTypes(companyId, { includeInactive = true } = {}) {
  await ensureDefaults(companyId);
  const [types] = await pool.query(
    `SELECT t.*, (SELECT COUNT(*) FROM crm_clients c WHERE c.client_type_id = t.id) AS client_count
       FROM client_types t WHERE t.company_id = ? ${includeInactive ? '' : 'AND t.is_active = 1'}
      ORDER BY t.sort_order, t.name`,
    [companyId]
  );
  if (!types.length) return [];
  const [links] = await pool.query(
    `SELECT l.client_type_id, l.identifier_type_id, l.is_required, i.name
       FROM client_type_identifiers l JOIN client_identifier_types i ON i.id = l.identifier_type_id
      WHERE l.client_type_id IN (?) ORDER BY i.sort_order, i.name`,
    [types.map((t) => t.id)]
  );
  const [lists] = await pool.query(
    `SELECT l.client_type_id, l.checklist_type_id, ct.name, ct.is_active
       FROM client_type_checklists l JOIN checklist_types ct ON ct.id = l.checklist_type_id
      WHERE l.client_type_id IN (?) ORDER BY ct.name`,
    [types.map((t) => t.id)]
  );
  return types.map((t) => ({
    ...t,
    is_active: Boolean(t.is_active),
    checklists: lists.filter((l) => l.client_type_id === t.id)
      .map((l) => ({ checklist_type_id: l.checklist_type_id, name: l.name, is_active: Boolean(l.is_active) })),
    identifiers: links.filter((l) => l.client_type_id === t.id)
      .map((l) => ({ identifier_type_id: l.identifier_type_id, name: l.name, is_required: Boolean(l.is_required) })),
  }));
}

function checkPattern(pattern) {
  if (!pattern) return null;
  try {
    // eslint-disable-next-line no-new
    new RegExp(pattern);
    return pattern;
  } catch {
    throw new ClientProfileError('The format check is not a valid regular expression');
  }
}

async function saveIdentifierType(companyId, id, body) {
  const fields = {
    name: body.name !== undefined ? String(body.name).trim().slice(0, 120) : undefined,
    applies_to: body.appliesTo,
    kind: body.kind,
    uniqueness: body.uniqueness,
    pattern: body.pattern !== undefined ? checkPattern(String(body.pattern || '').trim() || null) : undefined,
    hint: body.hint !== undefined ? (String(body.hint || '').trim().slice(0, 190) || null) : undefined,
    is_active: body.isActive !== undefined ? (body.isActive ? 1 : 0) : undefined,
    sort_order: body.sortOrder,
  };
  const set = Object.entries(fields).filter(([, v]) => v !== undefined);
  try {
    if (id) {
      const [r] = await pool.query(`UPDATE client_identifier_types SET ${set.map(([k]) => `${k} = ?`).join(', ')} WHERE id = ? AND company_id = ?`, [...set.map(([, v]) => v), id, companyId]);
      if (!r.affectedRows) throw new ClientProfileError('Identifier not found', 404);
      return id;
    }
    if (!fields.name) throw new ClientProfileError('A name is required');
    const [r] = await pool.query(
      `INSERT INTO client_identifier_types (company_id, ${set.map(([k]) => k).join(', ')}) VALUES (?, ${set.map(() => '?').join(', ')})`,
      [companyId, ...set.map(([, v]) => v)]
    );
    return r.insertId;
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') throw new ClientProfileError('An identifier with this name already exists', 409);
    throw err;
  }
}

async function deleteIdentifierType(companyId, id) {
  const [[row]] = await pool.query(
    'SELECT t.id, (SELECT COUNT(*) FROM client_identifiers ci WHERE ci.identifier_type_id = t.id) AS n FROM client_identifier_types t WHERE t.id = ? AND t.company_id = ?',
    [id, companyId]
  );
  if (!row) throw new ClientProfileError('Identifier not found', 404);
  if (row.n) throw new ClientProfileError(`${row.n} client(s) have a value for this identifier — turn it off instead of deleting it`, 409);
  await pool.query('DELETE FROM client_type_identifiers WHERE identifier_type_id = ?', [id]);
  await pool.query('DELETE FROM client_identifier_types WHERE id = ?', [id]);
}

async function saveType(companyId, id, body) {
  const fields = {
    name: body.name !== undefined ? String(body.name).trim().slice(0, 120) : undefined,
    category: body.category,
    description: body.description !== undefined ? (String(body.description || '').trim().slice(0, 255) || null) : undefined,
    is_active: body.isActive !== undefined ? (body.isActive ? 1 : 0) : undefined,
    sort_order: body.sortOrder,
  };
  const set = Object.entries(fields).filter(([, v]) => v !== undefined);
  let typeId = id;
  try {
    if (id) {
      if (set.length) {
        const [r] = await pool.query(`UPDATE client_types SET ${set.map(([k]) => `${k} = ?`).join(', ')} WHERE id = ? AND company_id = ?`, [...set.map(([, v]) => v), id, companyId]);
        if (!r.affectedRows) throw new ClientProfileError('Client type not found', 404);
      }
      if (fields.category) {
        await pool.query('UPDATE crm_clients SET client_type = ? WHERE client_type_id = ? AND company_id = ?', [fields.category, id, companyId]);
      }
    } else {
      if (!fields.name) throw new ClientProfileError('A name is required');
      const [r] = await pool.query(
        `INSERT INTO client_types (company_id, ${set.map(([k]) => k).join(', ')}) VALUES (?, ${set.map(() => '?').join(', ')})`,
        [companyId, ...set.map(([, v]) => v)]
      );
      typeId = r.insertId;
    }
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') throw new ClientProfileError('A client type with this name already exists', 409);
    throw err;
  }
  if (Array.isArray(body.identifiers)) {
    const wanted = body.identifiers
      .map((i) => ({ id: Number(i.identifierTypeId), required: Boolean(i.isRequired) }))
      .filter((i) => Number.isInteger(i.id));
    if (wanted.length) {
      const [own] = await pool.query('SELECT id FROM client_identifier_types WHERE company_id = ? AND id IN (?)', [companyId, wanted.map((w) => w.id)]);
      if (own.length !== new Set(wanted.map((w) => w.id)).size) throw new ClientProfileError('Unknown identifier');
    }
    await pool.query('DELETE FROM client_type_identifiers WHERE client_type_id = ?', [typeId]);
    if (wanted.length) {
      await pool.query('INSERT IGNORE INTO client_type_identifiers (client_type_id, identifier_type_id, is_required) VALUES ?', [wanted.map((w) => [typeId, w.id, w.required ? 1 : 0])]);
    }
  }
  if (Array.isArray(body.checklistTypeIds)) {
    // One checklist per client: a type starts with at most one checklist.
    const wanted = [...new Set(body.checklistTypeIds.map(Number).filter(Number.isInteger))].slice(0, 1);
    if (wanted.length) {
      const [own] = await pool.query('SELECT id FROM checklist_types WHERE company_id = ? AND id IN (?)', [companyId, wanted]);
      if (own.length !== wanted.length) throw new ClientProfileError('Unknown checklist type');
    }
    await pool.query('DELETE FROM client_type_checklists WHERE client_type_id = ?', [typeId]);
    if (wanted.length) await pool.query('INSERT IGNORE INTO client_type_checklists (client_type_id, checklist_type_id) VALUES ?', [wanted.map((c) => [typeId, c])]);
    if (body.applyToExisting) {
      const [clients] = await pool.query('SELECT id FROM crm_clients WHERE company_id = ? AND client_type_id = ?', [companyId, typeId]);
      for (const c of clients) {
        // eslint-disable-next-line no-await-in-loop
        await assignChecklists(companyId, c.id, typeId, body.userId || null);
      }
    }
  }
  return typeId;
}

/**
 * Opens, for a client, every active checklist its client type starts with
 * (ones it already has are left alone). Returns the names opened.
 */
async function assignChecklists(companyId, clientId, clientTypeId, userId) {
  if (!clientTypeId) return [];
  // One checklist per client: the type's checklist (the first, if several were linked before).
  const [wanted] = await pool.query(
    `SELECT t.id, t.name FROM client_type_checklists l
       JOIN checklist_types t ON t.id = l.checklist_type_id AND t.company_id = ? AND t.is_active = 1
      WHERE l.client_type_id = ?
        AND NOT EXISTS (SELECT 1 FROM client_checklists cc WHERE cc.client_id = ? AND cc.checklist_type_id = t.id)
      ORDER BY t.id LIMIT 1`,
    [companyId, clientTypeId, clientId]
  );
  if (!wanted.length) return [];
  await pool.query(
    'INSERT IGNORE INTO client_checklists (company_id, client_id, checklist_type_id, created_by) VALUES ?',
    [wanted.map((t) => [companyId, clientId, t.id, userId])]
  );
  return wanted.map((t) => t.name);
}

/**
 * The client's one checklist: the one for its client type (opened now if
 * the client doesn't have it yet), otherwise the oldest it has. Returns the
 * client_checklists id, or null when there is nothing to show.
 */
async function primaryChecklistId(companyId, clientId, userId) {
  const [[client]] = await pool.query('SELECT id, client_type_id FROM crm_clients WHERE id = ? AND company_id = ?', [clientId, companyId]);
  if (!client) return null;
  const [[linked]] = await pool.query(
    `SELECT t.id FROM client_type_checklists l
       JOIN checklist_types t ON t.id = l.checklist_type_id AND t.company_id = ?
      WHERE l.client_type_id = ? ORDER BY t.id LIMIT 1`,
    [companyId, client.client_type_id || 0]
  );
  if (linked) {
    const [[mine]] = await pool.query('SELECT id FROM client_checklists WHERE client_id = ? AND checklist_type_id = ?', [clientId, linked.id]);
    if (mine) return mine.id;
  }
  const [[any]] = await pool.query('SELECT id FROM client_checklists WHERE company_id = ? AND client_id = ? ORDER BY created_at, id LIMIT 1', [companyId, clientId]);
  if (any) return any.id;
  if (linked && userId) {
    await assignChecklists(companyId, clientId, client.client_type_id, userId);
    const [[made]] = await pool.query('SELECT id FROM client_checklists WHERE client_id = ? AND checklist_type_id = ?', [clientId, linked.id]);
    return made ? made.id : null;
  }
  return null;
}

/** After a type change: drops the client's other checklists that hold no files yet, so it keeps one. */
async function dropEmptyOtherChecklists(companyId, clientId, keepId) {
  if (!keepId) return 0;
  const [r] = await pool.query(
    `DELETE cc FROM client_checklists cc
      WHERE cc.company_id = ? AND cc.client_id = ? AND cc.id <> ?
        AND NOT EXISTS (SELECT 1 FROM client_checklist_files f WHERE f.client_checklist_id = cc.id)`,
    [companyId, clientId, keepId]
  );
  return r.affectedRows;
}

async function deleteType(companyId, id) {
  const [[row]] = await pool.query(
    'SELECT t.id, (SELECT COUNT(*) FROM crm_clients c WHERE c.client_type_id = t.id) AS n FROM client_types t WHERE t.id = ? AND t.company_id = ?',
    [id, companyId]
  );
  if (!row) throw new ClientProfileError('Client type not found', 404);
  if (row.n) throw new ClientProfileError(`${row.n} client(s) are of this type — turn it off instead of deleting it`, 409);
  await pool.query('DELETE FROM client_type_identifiers WHERE client_type_id = ?', [id]);
  await pool.query('DELETE FROM client_type_checklists WHERE client_type_id = ?', [id]);
  await pool.query('DELETE FROM client_types WHERE id = ?', [id]);
}

// ── Values and fraud checks ──────────────────────────────────────────

/**
 * Other clients holding the same identifier values.
 * @param {Array<{identifierTypeId:number, value:string}>} identifiers
 * @returns {Promise<Array<{identifier_type_id, identifier_name, uniqueness, value, clients: Array}>>}
 */
async function findMatches(companyId, identifiers, excludeClientId = null) {
  const list = (identifiers || []).filter((i) => i && String(i.value || '').trim());
  if (!list.length) return [];
  const [types] = await pool.query('SELECT * FROM client_identifier_types WHERE company_id = ? AND id IN (?)', [companyId, list.map((i) => Number(i.identifierTypeId))]);
  const byId = new Map(types.map((t) => [t.id, t]));
  const matches = [];
  for (const i of list) {
    const t = byId.get(Number(i.identifierTypeId));
    if (!t || t.uniqueness === 'none') continue; // eslint-disable-line no-continue
    const norm = normalize(i.value, t.kind);
    if (!norm) continue; // eslint-disable-line no-continue
    // eslint-disable-next-line no-await-in-loop
    const [clients] = await pool.query(
      `SELECT c.id, c.name, c.client_code, c.status, ct.name AS client_type_name, ci.value
         FROM client_identifiers ci
         JOIN crm_clients c ON c.id = ci.client_id
         LEFT JOIN client_types ct ON ct.id = c.client_type_id
        WHERE ci.company_id = ? AND ci.identifier_type_id = ? AND ci.normalized = ? ${excludeClientId ? 'AND ci.client_id <> ?' : ''}
        ORDER BY c.name LIMIT 20`,
      [companyId, t.id, norm, ...(excludeClientId ? [excludeClientId] : [])]
    );
    if (clients.length) {
      matches.push({ identifier_type_id: t.id, identifier_name: t.name, uniqueness: t.uniqueness, value: String(i.value).trim(), clients });
    }
  }
  return matches;
}

/**
 * Checks a client's identifiers against its type (required ones present,
 * format checks pass, nothing blocked by another client).
 * @returns {Promise<{rows: Array, warnings: Array}>} rows ready for saveIdentifiers
 * @throws {ClientProfileError} 422 (missing/invalid) or 409 (blocked duplicate, data.matches)
 */
async function validateIdentifiers(companyId, { clientTypeId, identifiers, excludeClientId }) {
  const all = await listIdentifierTypes(companyId);
  const byId = new Map(all.map((t) => [t.id, t]));
  const given = (identifiers || [])
    .map((i) => ({ identifierTypeId: Number(i.identifierTypeId), value: String(i.value == null ? '' : i.value).trim().slice(0, 190) }));
  for (const g of given) {
    const t = byId.get(g.identifierTypeId);
    if (!t) throw new ClientProfileError('Unknown identifier');
    if (g.value && t.pattern && !new RegExp(t.pattern).test(g.value)) {
      throw new ClientProfileError(`${t.name} "${g.value}" is not in the expected format${t.hint ? ` (${t.hint})` : ''}`);
    }
    if (g.value && t.kind === 'email' && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(g.value)) throw new ClientProfileError(`${t.name} is not a valid email address`);
  }
  if (clientTypeId) {
    const [types] = await pool.query(
      `SELECT l.identifier_type_id, i.name FROM client_type_identifiers l JOIN client_identifier_types i ON i.id = l.identifier_type_id
        WHERE l.client_type_id = ? AND l.is_required = 1 AND i.is_active = 1`,
      [clientTypeId]
    );
    const missing = types.filter((r) => !given.some((g) => g.identifierTypeId === r.identifier_type_id && g.value));
    if (missing.length) throw new ClientProfileError(`Required for this client type: ${missing.map((m) => m.name).join(', ')}`);
  }
  const matches = await findMatches(companyId, given, excludeClientId);
  const blocked = matches.filter((m) => m.uniqueness === 'block');
  if (blocked.length) {
    const m = blocked[0];
    throw new ClientProfileError(
      `${m.identifier_name} ${m.value} already belongs to ${m.clients.map((c) => c.name + (c.client_code ? ` (${c.client_code})` : '')).join(', ')}`,
      409,
      { matches: blocked }
    );
  }
  return {
    rows: given.map((g) => ({ ...g, normalized: normalize(g.value, byId.get(g.identifierTypeId).kind), name: byId.get(g.identifierTypeId).name })),
    warnings: matches,
  };
}

/** Writes a client's identifier values (empty value removes one). Returns a change summary for the audit trail. */
async function saveIdentifiers(companyId, clientId, rows, userId) {
  const [current] = await pool.query(
    'SELECT ci.identifier_type_id, ci.value, t.name FROM client_identifiers ci JOIN client_identifier_types t ON t.id = ci.identifier_type_id WHERE ci.client_id = ?',
    [clientId]
  );
  const changes = [];
  for (const r of rows) {
    const old = current.find((c) => c.identifier_type_id === r.identifierTypeId);
    if (!r.value) {
      if (old) {
        // eslint-disable-next-line no-await-in-loop
        await pool.query('DELETE FROM client_identifiers WHERE client_id = ? AND identifier_type_id = ?', [clientId, r.identifierTypeId]);
        changes.push(`${r.name}: removed ${old.value}`);
      }
      continue; // eslint-disable-line no-continue
    }
    if (old && old.value === r.value) continue; // eslint-disable-line no-continue
    // eslint-disable-next-line no-await-in-loop
    await pool.query(
      `INSERT INTO client_identifiers (company_id, client_id, identifier_type_id, value, normalized, created_by)
       VALUES (?, ?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE value = VALUES(value), normalized = VALUES(normalized)`,
      [companyId, clientId, r.identifierTypeId, r.value, r.normalized, userId || null]
    );
    changes.push(old ? `${r.name}: ${old.value} → ${r.value}` : `${r.name}: ${r.value}`);
  }
  return changes;
}

/** A client's identifiers, each with the other clients sharing its value. */
async function clientIdentifiers(companyId, clientId) {
  const [rows] = await pool.query(
    `SELECT ci.identifier_type_id, ci.value, ci.normalized, ci.updated_at, t.name, t.kind, t.uniqueness
       FROM client_identifiers ci JOIN client_identifier_types t ON t.id = ci.identifier_type_id
      WHERE ci.client_id = ? AND ci.company_id = ? ORDER BY t.sort_order, t.name`,
    [clientId, companyId]
  );
  const matches = await findMatches(companyId, rows.map((r) => ({ identifierTypeId: r.identifier_type_id, value: r.value })), clientId);
  return rows.map((r) => ({
    identifier_type_id: r.identifier_type_id,
    name: r.name,
    kind: r.kind,
    uniqueness: r.uniqueness,
    value: r.value,
    updated_at: r.updated_at,
    shared_with: (matches.find((m) => m.identifier_type_id === r.identifier_type_id) || { clients: [] }).clients,
  }));
}

/** SQL fragment: how many of client c's identifiers are shared with another client (for list flags). */
const SHARED_IDENTIFIER_COUNT_SQL = `(SELECT COUNT(DISTINCT ci.identifier_type_id) FROM client_identifiers ci
    JOIN client_identifier_types it ON it.id = ci.identifier_type_id AND it.uniqueness <> 'none'
   WHERE ci.client_id = c.id AND EXISTS (SELECT 1 FROM client_identifiers o
     WHERE o.company_id = ci.company_id AND o.identifier_type_id = ci.identifier_type_id AND o.normalized = ci.normalized AND o.client_id <> ci.client_id))`;

module.exports = {
  assignChecklists, primaryChecklistId, dropEmptyOtherChecklists,
  ClientProfileError, normalize, ensureDefaults,
  listTypes, listIdentifierTypes, saveType, deleteType, saveIdentifierType, deleteIdentifierType,
  findMatches, validateIdentifiers, saveIdentifiers, clientIdentifiers, SHARED_IDENTIFIER_COUNT_SQL,
};
