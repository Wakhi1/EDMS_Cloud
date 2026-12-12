/**
 * services/checklist.service.js
 * Dynamic document checklists for clients (routes/checklists.routes.js).
 *
 * An admin builds checklist types (Company, Sole Trader, Stokvel, Trust…),
 * each a list of document items marked Mandatory or Optional. A checklist
 * of a type is opened for a client, and a file uploaded under one of its
 * items becomes a normal repository record (encrypted, OCR'd, versioned,
 * linked to the client) named by the type's naming pattern
 * (utils/checklistFileName.js).
 *
 * An item is Available while its file's record is live — not archived or
 * disposed — so removing the record anywhere turns the item back to Missing.
 */
const { pool } = require('../config/db');
const logger = require('../config/logger');
const { logAudit } = require('./audit.service');
const aclService = require('./acl.service');
const access = require('./access.service');
const { invalidate } = require('./cache.service');
const { registerDocument, addDocumentVersion } = require('./document.service');
const { claimNextAvailable, releaseIndex, linkIndexToDocument } = require('./recordIndex.service');
const { autoTriggerWorkflow } = require('./workflow.service');
const naming = require('../utils/checklistFileName');
const { getSettingBool } = require('./settings.service');

/**
 * Settings → Clients: "Rename checklist files automatically". Off (the
 * default): a file keeps its own name unless the user types one. On: it is
 * named from the checklist type's pattern.
 */
const autoRename = () => getSettingBool('checklist_auto_rename', false);

/** File types a checklist item accepts. */
const ALLOWED_EXTENSIONS = ['.pdf', '.jpg', '.jpeg', '.png', '.docx'];
const DEAD_STATUSES = ['archived', 'disposed'];

class ChecklistError extends Error {
  constructor(message, status = 400, data) {
    super(message);
    this.status = status;
    this.data = data;
  }
}

const bool = (v) => v === true || v === 1 || v === '1' || v === 'true';

// ── Checklist types ──────────────────────────────────────────────────

async function listTypes(companyId, { includeInactive = false } = {}) {
  const [rows] = await pool.query(
    `SELECT t.*, dt.name AS document_type_name, f.path AS folder_path,
            (SELECT COUNT(*) FROM checklist_type_items i WHERE i.checklist_type_id = t.id AND i.retired_at IS NULL) AS item_count,
            (SELECT COUNT(*) FROM checklist_type_items i WHERE i.checklist_type_id = t.id AND i.retired_at IS NULL AND i.is_mandatory = 1) AS mandatory_count,
            (SELECT COUNT(*) FROM client_checklists c WHERE c.checklist_type_id = t.id) AS client_count
       FROM checklist_types t
       LEFT JOIN document_types dt ON dt.id = t.document_type_id
       LEFT JOIN folders f ON f.id = t.folder_id
      WHERE t.company_id = ? ${includeInactive ? '' : 'AND t.is_active = 1'}
      ORDER BY t.name`,
    [companyId]
  );
  return rows;
}

async function getType(companyId, typeId) {
  const [[type]] = await pool.query(
    `SELECT t.*, dt.name AS document_type_name, f.path AS folder_path
       FROM checklist_types t
       LEFT JOIN document_types dt ON dt.id = t.document_type_id
       LEFT JOIN folders f ON f.id = t.folder_id
      WHERE t.id = ? AND t.company_id = ?`,
    [typeId, companyId]
  );
  if (!type) return null;
  const [items] = await pool.query(
    `SELECT i.*, dt.name AS document_type_name
       FROM checklist_type_items i
       LEFT JOIN document_types dt ON dt.id = i.document_type_id
      WHERE i.checklist_type_id = ? AND i.retired_at IS NULL
      ORDER BY i.sort_order, i.id`,
    [type.id]
  );
  return { ...type, items };
}

// ── Client checklists ────────────────────────────────────────────────

function counters(items) {
  const live = items.filter((i) => !i.retired);
  const mandatory = live.filter((i) => i.is_mandatory);
  const optional = live.filter((i) => !i.is_mandatory);
  const available = live.filter((i) => i.is_available);
  const mandatoryAvailable = mandatory.filter((i) => i.is_available).length;
  return {
    mandatory_total: mandatory.length,
    mandatory_available: mandatoryAvailable,
    optional_total: optional.length,
    optional_available: optional.filter((i) => i.is_available).length,
    total: live.length,
    available: available.length,
    all_mandatory_available: mandatoryAvailable === mandatory.length,
    percent: live.length ? Math.round((available.length / live.length) * 100) : 0,
  };
}

/** The checklist row with its client and type, company-scoped; null when not found. */
async function checklistContext(companyId, checklistId) {
  const [[row]] = await pool.query(
    `SELECT cc.id, cc.client_id, cc.checklist_type_id, cc.created_at,
            c.name AS client_name, c.client_code, c.department_id AS client_department_id,
            t.name AS type_name, t.naming_pattern, t.sanitize_names, t.document_type_id, t.folder_id, t.is_active AS type_active
       FROM client_checklists cc
       JOIN crm_clients c ON c.id = cc.client_id
       JOIN checklist_types t ON t.id = cc.checklist_type_id
      WHERE cc.id = ? AND cc.company_id = ?`,
    [checklistId, companyId]
  );
  return row || null;
}

/** Full checklist: header, every item with its file and status, and the counters. */
async function loadChecklist(companyId, checklistId) {
  const ctx = await checklistContext(companyId, checklistId);
  if (!ctx) return null;
  const [rows] = await pool.query(
    `SELECT i.id AS item_id, i.label, i.description, i.is_mandatory, i.sort_order, i.retired_at, i.document_type_id AS item_document_type_id,
            f.id AS file_id, f.document_id, f.original_filename, f.stored_filename, f.uploaded_at, u.full_name AS uploaded_by_name,
            d.record_no, d.status AS document_status, v.mime_type, v.size_bytes, v.version_no
       FROM checklist_type_items i
       LEFT JOIN client_checklist_files f ON f.item_id = i.id AND f.client_checklist_id = ?
       LEFT JOIN documents d ON d.id = f.document_id
       LEFT JOIN document_versions v ON v.id = d.current_version_id
       LEFT JOIN users u ON u.id = f.uploaded_by
      WHERE i.checklist_type_id = ? AND (i.retired_at IS NULL OR f.id IS NOT NULL)
      ORDER BY i.sort_order, i.id`,
    [ctx.id, ctx.checklist_type_id]
  );

  let position = 0;
  const items = rows.map((r) => {
    const retired = r.retired_at != null;
    if (!retired) position += 1;
    const isAvailable = r.file_id != null && !DEAD_STATUSES.includes(r.document_status);
    return {
      item_id: r.item_id,
      item_no: retired ? null : position,
      label: r.label,
      description: r.description,
      is_mandatory: Boolean(r.is_mandatory),
      retired,
      is_available: isAvailable,
      status: isAvailable ? 'available' : 'missing',
      suggested_basename: naming.buildBaseName(ctx.naming_pattern, {
        clientName: ctx.client_name, clientCode: ctx.client_code, documentType: r.label,
        checklistType: ctx.type_name, itemNo: retired ? null : position,
      }, { sanitize: Boolean(ctx.sanitize_names) }),
      file: r.file_id == null ? null : {
        id: r.file_id,
        document_id: r.document_id,
        record_no: r.record_no,
        document_status: r.document_status,
        original_filename: r.original_filename,
        stored_filename: r.stored_filename,
        mime_type: r.mime_type,
        size_bytes: r.size_bytes,
        version_no: r.version_no,
        uploaded_at: r.uploaded_at,
        uploaded_by_name: r.uploaded_by_name,
      },
    };
  });

  return {
    id: ctx.id,
    created_at: ctx.created_at,
    client: { id: ctx.client_id, name: ctx.client_name, client_code: ctx.client_code },
    checklist_type: {
      id: ctx.checklist_type_id,
      name: ctx.type_name,
      naming_pattern: ctx.naming_pattern,
      sanitize_names: Boolean(ctx.sanitize_names),
      auto_rename: await autoRename(),
      is_active: Boolean(ctx.type_active),
      // Uploads need a folder and, per item, a repository document type (the item's own or the type's).
      filing_ready: Boolean(ctx.folder_id && (ctx.document_type_id || rows.every((r) => r.retired_at || r.item_document_type_id))),
    },
    items,
    counters: counters(items),
  };
}

/**
 * The name a checklist file is stored under: what the user typed, else the
 * type's pattern when auto-rename is on, else the file's own name.
 */
async function chooseName({ ctx, item, ext, requestedName, ownName, sanitize }) {
  if (requestedName && String(requestedName).trim()) return naming.finalFileName(requestedName, ext, { sanitize });
  if (await autoRename()) {
    return `${naming.buildBaseName(ctx.naming_pattern, {
      clientName: ctx.client_name, clientCode: ctx.client_code, documentType: item.label,
      checklistType: ctx.type_name, itemNo: await itemNumber(item),
    }, { sanitize })}${ext}`;
  }
  const own = String(ownName || 'file');
  return naming.finalFileName(own.slice(0, own.length - naming.extensionOf(own).length) || 'file', ext, { sanitize });
}

/** Every checklist opened for a client, each with its counters. */
async function listClientChecklists(companyId, clientId) {
  const [rows] = await pool.query(
    'SELECT id FROM client_checklists WHERE company_id = ? AND client_id = ? ORDER BY created_at',
    [companyId, clientId]
  );
  const out = [];
  for (const r of rows) {
    // eslint-disable-next-line no-await-in-loop
    const full = await loadChecklist(companyId, r.id);
    if (full) out.push({ id: full.id, created_at: full.created_at, checklist_type: full.checklist_type, counters: full.counters });
  }
  return out;
}

// ── Files ────────────────────────────────────────────────────────────

/** The checklist, the item (must belong to its type) and the item's current file row, or a ChecklistError. */
async function itemContext(companyId, checklistId, itemId) {
  const ctx = await checklistContext(companyId, checklistId);
  if (!ctx) throw new ChecklistError('Checklist not found', 404);
  const [[item]] = await pool.query(
    'SELECT * FROM checklist_type_items WHERE id = ? AND checklist_type_id = ?',
    [itemId, ctx.checklist_type_id]
  );
  if (!item) throw new ChecklistError('That item is not on this checklist', 404);
  const [[file]] = await pool.query(
    `SELECT f.*, d.status AS document_status, d.record_no
       FROM client_checklist_files f LEFT JOIN documents d ON d.id = f.document_id
      WHERE f.client_checklist_id = ? AND f.item_id = ?`,
    [ctx.id, item.id]
  );
  return { ctx, item, file: file || null };
}

async function itemNumber(item) {
  const [[row]] = await pool.query(
    `SELECT COUNT(*) AS n FROM checklist_type_items
      WHERE checklist_type_id = ? AND retired_at IS NULL AND (sort_order < ? OR (sort_order = ? AND id <= ?))`,
    [item.checklist_type_id, item.sort_order, item.sort_order, item.id]
  );
  return Number(row.n);
}

/**
 * Uploads (or replaces) the file of one checklist item.
 * [requestedName] overrides the standard name; [sanitize] defaults to the type's setting.
 * A live record is replaced by a new version of the same record; otherwise a new record is registered.
 */
async function uploadItemFile({ user, ip, checklistId, itemId, file, requestedName, sanitize, allowDuplicate }) {
  const { ctx, item, file: existing } = await itemContext(user.companyId, checklistId, itemId);
  if (item.retired_at) throw new ChecklistError('This item was removed from the checklist type; it no longer takes uploads', 409);

  const ext = naming.extensionOf(file.originalname);
  if (!ALLOWED_EXTENSIONS.includes(ext)) {
    throw new ChecklistError(`Checklist items take ${ALLOWED_EXTENSIONS.map((e) => e.slice(1).toUpperCase()).join(', ')} files`, 415);
  }
  const clean = sanitize === undefined || sanitize === null || sanitize === '' ? Boolean(ctx.sanitize_names) : bool(sanitize);
  const storedName = await chooseName({ ctx, item, ext, requestedName, ownName: file.originalname, sanitize: clean });
  const title = storedName.slice(0, -ext.length);

  // Replace: a new version of the record that is already there.
  if (existing && !DEAD_STATUSES.includes(existing.document_status)) {
    if (!(await aclService.effectiveCapabilities(user, existing.document_id)).includes('upload_version')) {
      throw new ChecklistError(`You are not permitted to replace ${existing.record_no}`, 403);
    }
    const version = await addDocumentVersion({
      documentId: existing.document_id, companyId: user.companyId, userId: user.id, ip,
      buffer: file.buffer, originalName: storedName, mimeType: file.mimetype,
    });
    await pool.query('UPDATE documents SET title = ? WHERE id = ?', [title, existing.document_id]);
    await pool.query(
      'UPDATE client_checklist_files SET original_filename = ?, stored_filename = ?, uploaded_by = ?, uploaded_at = NOW() WHERE id = ?',
      [file.originalname.slice(0, 255), storedName, user.id, existing.id]
    );
    await logAudit({
      userId: user.id, action: 'Edit', recordType: 'client', recordId: ctx.client_id,
      detail: `Checklist "${ctx.type_name}": replaced ${item.label} with ${storedName} (${existing.record_no} v${version.versionNo})`, ip,
    });
    return { replaced: true, documentId: existing.document_id, recordNo: existing.record_no, storedName };
  }

  // New record.
  const documentTypeId = item.document_type_id || ctx.document_type_id;
  if (!documentTypeId || !ctx.folder_id) {
    throw new ChecklistError(`The "${ctx.type_name}" checklist type has no filing destination yet — set its repository document type and folder in Clients → Checklist types`, 422);
  }
  // Indexes stay admin-issued: with none left for this document type the
  // upload is refused (NoAvailableIndexError -> 409, "ask an admin to add more").
  const claimed = await claimNextAvailable({ documentTypeId, companyId: user.companyId, userId: user.id });
  let result;
  try {
    result = await registerDocument({
      buffer: file.buffer, originalName: storedName, mimeType: file.mimetype,
      recordNo: claimed.indexValue, title, documentTypeId, folderId: ctx.folder_id,
      departmentId: ctx.client_department_id || undefined,
      customFields: [
        { label: 'Client', value: ctx.client_code ? `${ctx.client_name} (${ctx.client_code})` : ctx.client_name },
        { label: 'Checklist item', value: `${ctx.type_name}: ${item.label}` },
      ],
      userId: user.id, ip, allowDuplicate: bool(allowDuplicate),
    });
  } catch (err) {
    await releaseIndex(claimed.id);
    throw err;
  }
  await linkIndexToDocument(claimed.id, result.id);
  await pool.query('UPDATE documents SET client_id = ? WHERE id = ?', [ctx.client_id, result.id]);
  await pool.query(
    `INSERT INTO client_checklist_files (company_id, client_checklist_id, item_id, document_id, original_filename, stored_filename, uploaded_by)
     VALUES (?, ?, ?, ?, ?, ?, ?)
     ON DUPLICATE KEY UPDATE document_id = VALUES(document_id), original_filename = VALUES(original_filename),
       stored_filename = VALUES(stored_filename), uploaded_by = VALUES(uploaded_by), uploaded_at = NOW()`,
    [user.companyId, ctx.id, item.id, result.id, file.originalname.slice(0, 255), storedName, user.id]
  );
  invalidate(`dash:${user.companyId}`);
  await logAudit({
    userId: user.id, action: 'Capture', recordType: 'client', recordId: ctx.client_id,
    detail: `Checklist "${ctx.type_name}": ${item.label} uploaded as ${storedName} (${result.recordNo})`, ip,
  });

  if (await access.isModuleEnabled(user.companyId, 'workflow')) {
    autoTriggerWorkflow({ documentId: result.id, documentTypeId: Number(documentTypeId), folderId: Number(ctx.folder_id), ip })
      .catch((err) => logger.error('Auto-trigger workflow failed', { error: err.message, documentId: result.id }));
  }
  return { replaced: false, documentId: result.id, recordNo: result.recordNo, storedName };
}

/** Renames an item's file: the stored name, the record's title and its current version's file name. */
async function renameItemFile({ user, ip, checklistId, itemId, fileName, sanitize }) {
  const { ctx, item, file } = await itemContext(user.companyId, checklistId, itemId);
  if (!file) throw new ChecklistError('No file has been uploaded for this item', 404);
  if (!(await aclService.effectiveCapabilities(user, file.document_id)).includes('edit')) {
    throw new ChecklistError(`You are not permitted to rename ${file.record_no}`, 403);
  }
  const ext = naming.extensionOf(file.stored_filename);
  const clean = sanitize === undefined || sanitize === null ? Boolean(ctx.sanitize_names) : bool(sanitize);
  const storedName = naming.finalFileName(fileName, ext, { sanitize: clean });
  const title = ext ? storedName.slice(0, -ext.length) : storedName;

  await pool.query('UPDATE client_checklist_files SET stored_filename = ? WHERE id = ?', [storedName, file.id]);
  await pool.query('UPDATE documents SET title = ? WHERE id = ?', [title, file.document_id]);
  await pool.query(
    'UPDATE document_versions v JOIN documents d ON d.current_version_id = v.id SET v.file_name = ? WHERE d.id = ?',
    [storedName, file.document_id]
  );
  await logAudit({
    userId: user.id, action: 'Edit', recordType: 'document', recordId: file.document_id,
    detail: `Checklist "${ctx.type_name}" / ${item.label}: renamed ${file.stored_filename} to ${storedName}`, ip,
  });
  return { storedName };
}

/**
 * Takes the file off a checklist item (it goes back to Missing). With
 * [archiveRecord] the record also moves to the recycle bin (needs the
 * record's delete capability); otherwise it stays in the repository,
 * still linked to the client.
 */
async function removeItemFile({ user, ip, checklistId, itemId, archiveRecord }) {
  const { ctx, item, file } = await itemContext(user.companyId, checklistId, itemId);
  if (!file) throw new ChecklistError('No file has been uploaded for this item', 404);
  const archive = archiveRecord && !DEAD_STATUSES.includes(file.document_status);
  if (archive) {
    if (!(await aclService.effectiveCapabilities(user, file.document_id)).includes('delete')) {
      throw new ChecklistError(`You are not permitted to delete ${file.record_no} — remove it from the checklist but keep the record instead`, 403);
    }
    await pool.query('UPDATE documents SET status = "archived" WHERE id = ?', [file.document_id]);
    await logAudit({ userId: user.id, action: 'Delete', recordType: 'document', recordId: file.document_id, detail: `${file.record_no} archived (removed from client checklist)`, ip });
  }
  await pool.query('DELETE FROM client_checklist_files WHERE id = ?', [file.id]);
  await logAudit({
    userId: user.id, action: 'Edit', recordType: 'client', recordId: ctx.client_id,
    detail: `Checklist "${ctx.type_name}": removed ${file.stored_filename} from ${item.label}${archive ? ' (record archived)' : ''}`, ip,
  });
  return { archived: Boolean(archive) };
}

/**
 * Files a record that is already in the repository (from Repository or
 * Smart Upload) under a checklist item: links it to the client and marks
 * the item Available. A record already under the item is unlinked from it
 * (the record itself stays). The record's file is renamed only when the
 * user typed a name or auto-rename is on.
 */
async function linkExistingDocument({ user, ip, checklistId, itemId, documentId, requestedName, sanitize }) {
  const { ctx, item, file: existing } = await itemContext(user.companyId, checklistId, itemId);
  if (item.retired_at) throw new ChecklistError('This item was removed from the checklist type', 409);
  const [[doc]] = await pool.query(
    `SELECT d.id, d.record_no, d.status, d.client_id, v.file_name
       FROM documents d LEFT JOIN document_versions v ON v.id = d.current_version_id
      WHERE d.id = ? AND d.company_id = ?`,
    [documentId, user.companyId]
  );
  if (!doc) throw new ChecklistError('Record not found', 404);
  if (DEAD_STATUSES.includes(doc.status)) throw new ChecklistError(`${doc.record_no} is ${doc.status}; it cannot be filed under a checklist`, 409);
  if (!(await aclService.effectiveCapabilities(user, doc.id)).includes('edit')) {
    throw new ChecklistError(`You are not permitted to edit ${doc.record_no}`, 403);
  }
  if (doc.client_id && Number(doc.client_id) !== Number(ctx.client_id)) {
    throw new ChecklistError(`${doc.record_no} is linked to another client — unlink it there first`, 409);
  }
  const ownName = doc.file_name || doc.record_no;
  const ext = naming.extensionOf(ownName);
  if (!ALLOWED_EXTENSIONS.includes(ext)) {
    throw new ChecklistError(`Checklist items take ${ALLOWED_EXTENSIONS.map((e) => e.slice(1).toUpperCase()).join(', ')} files`, 415);
  }
  const clean = sanitize === undefined || sanitize === null || sanitize === '' ? Boolean(ctx.sanitize_names) : bool(sanitize);
  const storedName = await chooseName({ ctx, item, ext, requestedName, ownName, sanitize: clean });
  if (storedName !== ownName) {
    await pool.query('UPDATE document_versions v JOIN documents d ON d.current_version_id = v.id SET v.file_name = ? WHERE d.id = ?', [storedName, doc.id]);
  }
  await pool.query('UPDATE documents SET client_id = ? WHERE id = ?', [ctx.client_id, doc.id]);
  await pool.query(
    `INSERT INTO client_checklist_files (company_id, client_checklist_id, item_id, document_id, original_filename, stored_filename, uploaded_by)
     VALUES (?, ?, ?, ?, ?, ?, ?)
     ON DUPLICATE KEY UPDATE document_id = VALUES(document_id), original_filename = VALUES(original_filename),
       stored_filename = VALUES(stored_filename), uploaded_by = VALUES(uploaded_by), uploaded_at = NOW()`,
    [user.companyId, ctx.id, item.id, doc.id, ownName.slice(0, 255), storedName, user.id]
  );
  await logAudit({
    userId: user.id, action: 'Edit', recordType: 'client', recordId: ctx.client_id,
    detail: `Checklist "${ctx.type_name}": ${doc.record_no} filed under ${item.label}${existing && existing.document_id !== doc.id ? ` (replacing ${existing.record_no})` : ''}${storedName !== ownName ? ` as ${storedName}` : ''}`, ip,
  });
  return { documentId: doc.id, recordNo: doc.record_no, storedName };
}

module.exports = {
  ALLOWED_EXTENSIONS, ChecklistError,
  listTypes, getType, loadChecklist, listClientChecklists, checklistContext,
  uploadItemFile, renameItemFile, removeItemFile, linkExistingDocument,
};
