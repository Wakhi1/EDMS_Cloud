/**
 * utils/checklistFileName.js
 * Standard file names for documents uploaded against a client checklist
 * item. A checklist type carries a pattern such as the default
 *
 *   {client_name}_{client_code}_{document_type}   ->  Beketela Investment_2232_Form J.pdf
 *
 * Tokens (unknown tokens are left as typed):
 *   {client_name}     the client's name
 *   {client_code}     the client's code (empty when the client has none)
 *   {document_type}   the checklist item's label (Form J, Trading License…)
 *   {checklist_type}  the checklist type's name (Company, Stokvel…)
 *   {item_no}         the item's position in the checklist, two digits (01, 02…)
 *   {date}            the upload date, YYYYMMDD
 *
 * Empty tokens don't leave doubled or dangling separators behind
 * ("Beketela Investment__Form J" becomes "Beketela Investment_Form J").
 *
 * Sanitizing replaces the characters Windows and macOS refuse in file
 * names (/ \ : * ? " < > |) with "-", keeping spaces and underscores.
 * Path separators and control characters are always replaced, sanitizing
 * on or off, because the name is also part of the storage path.
 *
 * The Flutter app mirrors this in lib/features/clients/checklists/checklist_naming.dart.
 */
const DEFAULT_PATTERN = '{client_name}_{client_code}_{document_type}';
const TOKENS = ['client_name', 'client_code', 'document_type', 'checklist_type', 'item_no', 'date'];
const MAX_BASE_LENGTH = 180;

const ALWAYS_UNSAFE = /[/\\\u0000-\u001f\u007f]/g; // eslint-disable-line no-control-regex
const ILLEGAL = /[:*?"<>|]/g;

function yyyymmdd(date = new Date()) {
  const p = (n) => String(n).padStart(2, '0');
  return `${date.getFullYear()}${p(date.getMonth() + 1)}${p(date.getDate())}`;
}

/** Strips the always-unsafe characters and, when [sanitize], the illegal ones too. */
function cleanName(name, sanitize = true) {
  let out = String(name || '').replace(ALWAYS_UNSAFE, '-');
  if (sanitize) out = out.replace(ILLEGAL, '-');
  // Windows also refuses names ending in a dot or space.
  out = out.replace(/\s+/g, ' ').trim().replace(/[. ]+$/, '');
  return out.slice(0, MAX_BASE_LENGTH).trim();
}

/** Collapses the separators an empty token leaves behind. */
function tidySeparators(name) {
  return name
    .replace(/([_\-.])(?:\s*\1)+/g, '$1') // "__", "_ _" -> "_"
    .replace(/^[\s_\-.]+|[\s_\-]+$/g, '');
}

/**
 * The file name (without extension) a pattern gives for one upload.
 * @param {string} pattern
 * @param {{clientName?: string, clientCode?: string, documentType?: string, checklistType?: string, itemNo?: number, date?: Date}} ctx
 * @param {{sanitize?: boolean}} [opts]
 */
function buildBaseName(pattern, ctx, { sanitize = true } = {}) {
  const values = {
    client_name: ctx.clientName || '',
    client_code: ctx.clientCode || '',
    document_type: ctx.documentType || '',
    checklist_type: ctx.checklistType || '',
    item_no: ctx.itemNo ? String(ctx.itemNo).padStart(2, '0') : '',
    date: yyyymmdd(ctx.date),
  };
  const filled = String(pattern || DEFAULT_PATTERN).replace(/\{(\w+)\}/g, (whole, token) => (
    Object.prototype.hasOwnProperty.call(values, token) ? String(values[token]).trim() : whole
  ));
  return tidySeparators(cleanName(tidySeparators(filled), sanitize)) || 'document';
}

/** ".pdf" from "scan.PDF" (lower-cased), "" when there is none. */
function extensionOf(fileName) {
  const m = /\.([A-Za-z0-9]{1,8})$/.exec(String(fileName || ''));
  return m ? `.${m[1].toLowerCase()}` : '';
}

/**
 * A user-typed name (with or without the extension) made safe, always
 * ending in [ext] — the extension of the actual file can't be changed.
 */
function finalFileName(requested, ext, { sanitize = true } = {}) {
  let base = String(requested || '');
  if (ext && base.toLowerCase().endsWith(ext)) base = base.slice(0, -ext.length);
  base = cleanName(base, sanitize) || 'document';
  return `${base}${ext}`;
}

/** Checks a pattern uses at least one token and only known ones. Returns an error message or null. */
function validatePattern(pattern) {
  const p = String(pattern || '').trim();
  if (!p) return 'The naming pattern is empty';
  if (p.length > 255) return 'The naming pattern is too long';
  const used = [...p.matchAll(/\{(\w+)\}/g)].map((m) => m[1]);
  if (!used.length) return `The naming pattern needs at least one token, e.g. ${DEFAULT_PATTERN}`;
  const unknown = used.filter((t) => !TOKENS.includes(t));
  if (unknown.length) return `Unknown token(s): ${unknown.map((t) => `{${t}}`).join(', ')}. Use ${TOKENS.map((t) => `{${t}}`).join(' ')}`;
  return null;
}

module.exports = {
  DEFAULT_PATTERN, TOKENS, buildBaseName, finalFileName, extensionOf, cleanName, validatePattern, yyyymmdd,
};
