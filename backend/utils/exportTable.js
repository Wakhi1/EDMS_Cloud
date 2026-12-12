/**
 * utils/exportTable.js
 * Shared CSV/XLSX/PDF table generation for every export button in the app
 * (Audit Trail, Reports) — one place that knows how to turn a set of
 * {title, headers, rows} sections into each of the three formats, so the
 * three buttons on a given screen always describe the same data.
 */
const XLSX = require('xlsx');
const { buildPdfReport } = require('./pdfReport');

function toCsv(headers, rows) {
  const esc = (v) => (v === null || v === undefined ? '' : `"${String(v).replace(/"/g, '""')}"`);
  const header = headers.map(esc).join(',');
  const body = rows.map((r) => headers.map((h) => esc(r[h])).join(',')).join('\n');
  return `${header}\n${body}`;
}

/**
 * sections: [{ name, headers, rows }] — one worksheet per section.
 * [companyName]: when given, prepends a "Cover" sheet naming the
 * deployment — the installed `xlsx` package (community SheetJS) can't
 * write cell styling/colors on the free tier, so this is XLSX's entire
 * "branding" surface; visual logo/color branding lives in the PDF export.
 */
function toXlsxBuffer(sections, { companyName } = {}) {
  const wb = XLSX.utils.book_new();
  const usedNames = new Set();
  if (companyName) {
    const coverWs = XLSX.utils.aoa_to_sheet([[companyName], ['Reports Export'], [`Generated ${new Date().toISOString()}`]]);
    XLSX.utils.book_append_sheet(wb, coverWs, 'Cover');
    usedNames.add('Cover');
  }
  for (const { name, headers, rows } of sections) {
    const data = [headers, ...rows.map((r) => headers.map((h) => r[h] ?? ''))];
    const ws = XLSX.utils.aoa_to_sheet(data);
    // Excel sheet names are capped at 31 chars and must be unique within the workbook.
    let sheetName = name.slice(0, 31);
    let n = 2;
    while (usedNames.has(sheetName)) sheetName = `${name.slice(0, 28)} ${n++}`;
    usedNames.add(sheetName);
    XLSX.utils.book_append_sheet(wb, ws, sheetName);
  }
  return XLSX.write(wb, { type: 'buffer', bookType: 'xlsx' });
}

/**
 * sections: [{ title, headers, rows }] → a professional PDF report (see
 * utils/pdfReport.js): branded header, optional summary figures, key
 * findings, formatted tables, page numbers and an optional sign-off page.
 * opts: { branding, logo, signature, subtitle, generatedBy, classification, orientation, summary }
 */
async function toPdfBuffer(documentTitle, sections, opts = {}) {
  return buildPdfReport(documentTitle, sections, opts);
}

module.exports = { toCsv, toXlsxBuffer, toPdfBuffer };
