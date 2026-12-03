/**
 * scripts/fix-generic-mime-types.js
 * One-off, idempotent repair for records uploaded before the upload
 * middleware normalised content types — chiefly files sent by the local
 * watched-folder agent, which arrived as application/octet-stream and so
 * were never OCR'd, page-counted or previewable.
 *
 * For every version whose stored mime_type is generic but whose file
 * extension maps to a real type (utils/mimeType.js), it:
 *   1. sets document_versions.mime_type and document_storage_objects.content_type
 *   2. downloads + decrypts the file (in memory only) and, where still
 *      missing, fills ocr_text and page_count.
 * Safe to re-run: once a version's type is fixed it is no longer selected.
 *
 * Run manually from backend/:
 *   node scripts/fix-generic-mime-types.js            (fix + OCR)
 *   node scripts/fix-generic-mime-types.js --dry-run  (list what would change)
 */
require('dotenv').config();
const { pool } = require('../config/db');
const logger = require('../config/logger');
const { envelopeDecryptFile } = require('../services/crypto.service');
const storageService = require('../services/storage/storage.service');
const { extractText } = require('../services/ocr.service');
const { countPages } = require('../services/pageCount.service');
const { mimeFromExtension, isGenericMimeType } = require('../utils/mimeType');

const DRY_RUN = process.argv.includes('--dry-run');

// In production the logger only writes to logs/ — echo progress to the
// terminal too, so whoever runs this sees what happened.
function report(level, message, meta = {}) {
  logger[level](message, meta);
  const line = `${message} ${Object.keys(meta).length ? JSON.stringify(meta) : ''}`.trim();
  (level === 'info' ? console.log : console.error)(line);
}

async function run() {
  const [versions] = await pool.query(
    `SELECT dv.id, dv.file_name, dv.mime_type, dv.ocr_text IS NULL AS needs_text, dv.page_count IS NULL AS needs_pages,
            dv.storage_object_id, dso.provider, dso.bucket_or_container, dso.object_key, dso.region, dso.is_encrypted,
            dek.wrapped_dek, dek.dek_iv, dek.dek_auth_tag, dek.file_iv, dek.file_auth_tag
     FROM document_versions dv
     JOIN document_storage_objects dso ON dso.id = dv.storage_object_id
     LEFT JOIN document_encryption_keys dek ON dek.document_version_id = dv.id
     WHERE dv.mime_type IS NULL OR dv.mime_type IN ('', 'application/octet-stream', 'binary/octet-stream', 'application/unknown', 'application/x-unknown')`
  );

  let fixed = 0;
  let skipped = 0;
  let failed = 0;
  for (const v of versions) {
    const mime = mimeFromExtension(v.file_name);
    if (isGenericMimeType(mime)) { skipped += 1; continue; } // eslint-disable-line no-continue
    if (DRY_RUN) {
      report('info', 'Would fix', { versionId: v.id, fileName: v.file_name, mime });
      fixed += 1;
      continue; // eslint-disable-line no-continue
    }
    try {
      let text = null;
      let pages = { count: null, estimated: false };
      if (v.needs_text || v.needs_pages) {
        // eslint-disable-next-line no-await-in-loop
        const fetched = await storageService.downloadEncrypted(v);
        const plaintext = v.is_encrypted
          ? envelopeDecryptFile({
              encryptedFile: fetched,
              fileIv: v.file_iv,
              fileAuthTag: v.file_auth_tag,
              wrappedDek: v.wrapped_dek,
              dekIv: v.dek_iv,
              dekAuthTag: v.dek_auth_tag,
            })
          : fetched;
        // eslint-disable-next-line no-await-in-loop
        if (v.needs_text) ({ text } = await extractText(plaintext, mime, v.file_name));
        // eslint-disable-next-line no-await-in-loop
        if (v.needs_pages) pages = await countPages(plaintext, mime, v.file_name);
      }
      // eslint-disable-next-line no-await-in-loop
      await pool.query(
        `UPDATE document_versions
         SET mime_type = ?, ocr_text = COALESCE(ocr_text, ?),
             page_count_estimated = IF(page_count IS NULL, ?, page_count_estimated),
             page_count = COALESCE(page_count, ?)
         WHERE id = ?`,
        [mime, text, pages.estimated ? 1 : 0, pages.count, v.id]
      );
      // eslint-disable-next-line no-await-in-loop
      await pool.query('UPDATE document_storage_objects SET content_type = ? WHERE id = ?', [mime, v.storage_object_id]);
      fixed += 1;
      report('info', 'Fixed version', { versionId: v.id, fileName: v.file_name, mime, ocrChars: text ? text.length : 0, pages: pages.count });
    } catch (err) {
      failed += 1;
      report('warn', 'Could not fix version', { versionId: v.id, fileName: v.file_name, error: err.message });
    }
  }
  report('info', `fix-generic-mime-types: ${DRY_RUN ? 'dry run ' : ''}done`, { total: versions.length, fixed, skippedUnknownExtension: skipped, failed });
  process.exit(0);
}

run().catch((err) => {
  report('error', 'fix-generic-mime-types failed', { error: err.message });
  process.exit(1);
});
