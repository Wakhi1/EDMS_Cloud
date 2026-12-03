/**
 * utils/mimeType.js
 * Filesystem/FTP/email intake sources have no browser-supplied
 * Content-Type header (unlike multipart uploads), so infer one from the
 * file extension — covers the types services/ocr.service.js knows how to
 * extract text from and the viewer can preview, plus a safe
 * binary-octet-stream fallback. Kept in step with the Flutter app's
 * frontend/lib/core/utils/mime_type.dart.
 *
 * Multipart uploads can also arrive without a useful type: the local agent
 * (and some scripts/clients) post plain Blobs, which multer reports as
 * application/octet-stream. resolveMimeType() replaces such a generic type
 * with the one implied by the extension, so OCR, page counting and the
 * preview all see the real file type.
 */
const EXTENSION_MIME_MAP = {
  pdf: 'application/pdf',
  docx: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  doc: 'application/msword',
  xlsx: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  xls: 'application/vnd.ms-excel',
  csv: 'text/csv',
  txt: 'text/plain',
  png: 'image/png',
  jpg: 'image/jpeg',
  jpeg: 'image/jpeg',
  gif: 'image/gif',
  webp: 'image/webp',
  bmp: 'image/bmp',
  tif: 'image/tiff',
  tiff: 'image/tiff',
};

/** Content types that say nothing about the file — worth replacing with the extension's type. */
const GENERIC_MIME_TYPES = new Set(['', 'application/octet-stream', 'binary/octet-stream', 'application/unknown', 'application/x-unknown']);

function mimeFromExtension(fileName) {
  const ext = (String(fileName || '').split('.').pop() || '').toLowerCase();
  return EXTENSION_MIME_MAP[ext] || 'application/octet-stream';
}

/** [supplied] unless it's missing/generic, in which case the extension's type. */
function resolveMimeType(fileName, supplied) {
  const mime = String(supplied || '').split(';')[0].trim().toLowerCase();
  if (!GENERIC_MIME_TYPES.has(mime)) return mime;
  return mimeFromExtension(fileName);
}

function isGenericMimeType(mime) {
  return GENERIC_MIME_TYPES.has(String(mime || '').split(';')[0].trim().toLowerCase());
}

module.exports = { mimeFromExtension, resolveMimeType, isGenericMimeType };
