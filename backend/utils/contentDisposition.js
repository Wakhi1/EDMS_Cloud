/**
 * utils/contentDisposition.js
 * A Content-Disposition header value that is safe for any file name:
 * quotes, control characters and non-ASCII (e.g. "Résumé “final”.pdf")
 * would otherwise make Node reject the header and fail the response.
 * Sends an ASCII fallback plus the RFC 5987 UTF-8 name browsers prefer.
 */
function contentDisposition(type, fileName) {
  const name = String(fileName || 'download').replace(/[\r\n]/g, ' ');
  const ascii = name.replace(/[^\x20-\x7e]/g, '_').replace(/["\\]/g, '_');
  const encoded = encodeURIComponent(name).replace(/['()*]/g, (c) => `%${c.charCodeAt(0).toString(16).toUpperCase()}`);
  return `${type}; filename="${ascii}"; filename*=UTF-8''${encoded}`;
}

module.exports = { contentDisposition };
