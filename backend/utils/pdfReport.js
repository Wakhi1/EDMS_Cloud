/**
 * utils/pdfReport.js
 * Professional, printable PDF reports built with pdf-lib (no layout engine):
 *
 *   * branded header band (logo, organisation, report title, period / filters,
 *     generated date and by whom, classification label);
 *   * optional summary figures (KPI tiles) and key findings with severity
 *     colours;
 *   * one table per section — readable column headings, numbers with
 *     thousands separators, sizes in KB/MB/GB, dates in plain English,
 *     numeric columns right-aligned, columns sized to their content, long
 *     text wrapped, zebra rows, the heading repeated on each new page, an
 *     inline bar for "total" columns and a totals row;
 *   * a footer on every page: organisation · report · page X of Y;
 *   * an optional sign-off page with the signer's saved signature.
 *
 * Text is drawn with the standard Helvetica fonts, which only cover the
 * Windows-1252 character set; anything outside it is replaced rather than
 * failing the export.
 */
const { PDFDocument, rgb, StandardFonts } = require('pdf-lib');

const A4 = [595.28, 841.89];
const MARGIN = 40;

const INK = rgb(0.13, 0.15, 0.18);
const INK2 = rgb(0.36, 0.39, 0.44);
const INK3 = rgb(0.55, 0.58, 0.62);
const LINE = rgb(0.86, 0.87, 0.89);
const ZEBRA = rgb(0.965, 0.97, 0.975);
const WHITE = rgb(1, 1, 1);
const SEVERITY = {
  critical: rgb(0.78, 0.16, 0.16),
  warning: rgb(0.85, 0.52, 0.05),
  info: rgb(0.13, 0.42, 0.78),
  good: rgb(0.1, 0.55, 0.3),
};

/** '#RRGGBB' -> pdf-lib rgb(), or null. */
function hexToRgb(hex) {
  const m = typeof hex === 'string' ? /^#?([0-9a-f]{6})$/i.exec(hex.trim()) : null;
  if (!m) return null;
  const int = parseInt(m[1], 16);
  return rgb(((int >> 16) & 255) / 255, ((int >> 8) & 255) / 255, (int & 255) / 255);
}

function tint(color, amount) {
  return rgb(color.red + (1 - color.red) * amount, color.green + (1 - color.green) * amount, color.blue + (1 - color.blue) * amount);
}

// ── Values ───────────────────────────────────────────────────────────

const LABELS = {
  totalBytes: 'Total size', usedBytes: 'Used', capacityBytes: 'Capacity', objectCount: 'Stored objects', documentCount: 'Records',
  avgSuccessRate: 'Avg success (%)', avgDaysToFirstDecision: 'Avg days to first decision', userName: 'User',
  retentionClass: 'Retention class', created_at: 'Date / time', user_name: 'User', record_type: 'Record type',
  record_id: 'Record', ip_address: 'IP address', id: '#', total: 'Total', count: 'Count',
};

function humanize(key) {
  if (LABELS[key]) return LABELS[key];
  const words = String(key).replace(/_/g, ' ').replace(/([a-z])([A-Z])/g, '$1 $2').trim();
  return words ? words[0].toUpperCase() + words.slice(1).toLowerCase() : key;
}

const isBytesKey = (k) => /bytes$/i.test(k);
const isDateKey = (k) => /(_at|At|date|Date)$/.test(k) || k === 'created_at';

function formatBytes(n) {
  const v = Number(n) || 0;
  if (v < 1024) return `${v} B`;
  const units = ['KB', 'MB', 'GB', 'TB'];
  let x = v / 1024;
  let i = 0;
  while (x >= 1024 && i < units.length - 1) { x /= 1024; i += 1; }
  return `${x.toFixed(x >= 100 ? 0 : 1)} ${units[i]}`;
}

const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

function formatDate(v, withTime = true) {
  const d = v instanceof Date ? v : new Date(v);
  if (Number.isNaN(d.getTime())) return String(v);
  const date = `${d.getDate()} ${MONTHS[d.getMonth()]} ${d.getFullYear()}`;
  if (!withTime) return date;
  return `${date}, ${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
}

function isNumeric(v) {
  return typeof v === 'number' || (typeof v === 'string' && /^-?\d+(\.\d+)?$/.test(v.trim()));
}

function formatCell(key, v) {
  if (v === null || v === undefined || v === '') return '—';
  if (isBytesKey(key) && isNumeric(v)) return formatBytes(v);
  if (v instanceof Date || (isDateKey(key) && !Number.isNaN(new Date(v).getTime()))) return formatDate(v);
  if (/^\d{4}-\d{2}$/.test(String(v))) {
    const [y, m] = String(v).split('-');
    return `${MONTHS[Number(m) - 1]} ${y}`;
  }
  if (isNumeric(v)) {
    const n = Number(v);
    return Number.isInteger(n) ? n.toLocaleString('en-GB') : n.toLocaleString('en-GB', { maximumFractionDigits: 1 });
  }
  const s = String(v);
  return s.length && /^[a-z_]+$/.test(s) ? s.replace(/_/g, ' ').replace(/^./, (c) => c.toUpperCase()) : s;
}

// ── Builder ──────────────────────────────────────────────────────────

class ReportBuilder {
  constructor(pdf, fonts, opts) {
    this.pdf = pdf;
    this.font = fonts.regular;
    this.bold = fonts.bold;
    this.opts = opts;
    this.accent = hexToRgb(opts.branding?.primaryColor) || rgb(0.09, 0.33, 0.65);
    this.size = opts.orientation === 'landscape' ? [A4[1], A4[0]] : A4;
    this.width = this.size[0] - MARGIN * 2;
    this.pages = [];
    this.safeCache = new Map();
  }

  /** Text the standard fonts can draw (Windows-1252); other characters become "?". */
  safe(text) {
    const s = String(text ?? '');
    let out = '';
    for (const ch of s) {
      let ok = this.safeCache.get(ch);
      if (ok === undefined) {
        try { this.font.encodeText(ch); ok = true; } catch { ok = false; }
        this.safeCache.set(ch, ok);
      }
      out += ok ? ch : (ch === '\n' || ch === '\t' ? ' ' : '?');
    }
    return out;
  }

  textWidth(text, size, bold = false) {
    return (bold ? this.bold : this.font).widthOfTextAtSize(this.safe(text), size);
  }

  /** Splits text into lines no wider than `width`; at most `maxLines`, the last one ending in "…". */
  wrap(text, width, size, { bold = false, maxLines = 3 } = {}) {
    const words = this.safe(text).split(/\s+/).filter(Boolean);
    const lines = [];
    let line = '';
    const fits = (t) => this.textWidth(t, size, bold) <= width;
    for (const w of words) {
      const candidate = line ? `${line} ${w}` : w;
      if (fits(candidate)) { line = candidate; continue; }
      if (line) lines.push(line);
      line = w;
      while (!fits(line) && line.length > 1) {
        // A single word wider than the column: break it.
        let cut = line.length - 1;
        while (cut > 1 && !fits(line.slice(0, cut))) cut -= 1;
        lines.push(line.slice(0, cut));
        line = line.slice(cut);
      }
    }
    if (line) lines.push(line);
    if (lines.length <= maxLines) return lines.length ? lines : [''];
    const kept = lines.slice(0, maxLines);
    let last = kept[maxLines - 1];
    while (last.length > 1 && !fits(`${last}…`)) last = last.slice(0, -1);
    kept[maxLines - 1] = `${last}…`;
    return kept;
  }

  newPage() {
    this.page = this.pdf.addPage(this.size);
    this.pages.push(this.page);
    this.y = this.size[1] - MARGIN;
    if (this.pages.length > 1) this.runningHeader();
  }

  ensure(height) {
    if (this.y - height < MARGIN + 24) {
      this.newPage();
      return true;
    }
    return false;
  }

  text(t, x, y, { size = 9, bold = false, color = INK } = {}) {
    this.page.drawText(this.safe(t), { x, y, size, font: bold ? this.bold : this.font, color });
  }

  /** The thin heading on every page after the first. */
  runningHeader() {
    const { branding, title } = this.opts;
    this.page.drawRectangle({ x: 0, y: this.size[1] - 6, width: this.size[0], height: 6, color: this.accent });
    this.text(`${branding?.name ? `${branding.name}  ·  ` : ''}${title}`, MARGIN, this.size[1] - 26, { size: 8.5, bold: true, color: INK2 });
    this.page.drawLine({ start: { x: MARGIN, y: this.size[1] - 32 }, end: { x: this.size[0] - MARGIN, y: this.size[1] - 32 }, thickness: 0.5, color: LINE });
    this.y = this.size[1] - 48;
  }

  async header() {
    const { branding, logo, title, subtitle, generatedBy, classification } = this.opts;
    const bandH = 92;
    const top = this.size[1];
    this.page.drawRectangle({ x: 0, y: top - bandH, width: this.size[0], height: bandH, color: this.accent });
    this.page.drawRectangle({ x: 0, y: top - bandH - 4, width: this.size[0], height: 4, color: tint(this.accent, 0.55) });

    let x = MARGIN;
    if (logo?.buffer) {
      try {
        const img = logo.contentType?.includes('png') ? await this.pdf.embedPng(logo.buffer) : await this.pdf.embedJpg(logo.buffer);
        const scale = Math.min(44 / img.height, 140 / img.width);
        const w = img.width * scale;
        const h = img.height * scale;
        const y0 = top - 46 - h / 2;
        // White plate so dark logos stay legible on the brand colour.
        this.page.drawRectangle({ x: MARGIN - 6, y: y0 - 6, width: w + 12, height: h + 12, color: WHITE });
        this.page.drawImage(img, { x: MARGIN, y: y0, width: w, height: h });
        x = MARGIN + w + 22;
      } catch {
        // An unusable logo just leaves the header text-only.
      }
    }
    this.text((branding?.name || 'Records report').toUpperCase(), x, top - 34, { size: 9, bold: true, color: tint(this.accent, 0.75) });
    this.text(title, x, top - 56, { size: 20, bold: true, color: WHITE });
    if (subtitle) this.text(subtitle, x, top - 74, { size: 9.5, color: tint(this.accent, 0.82) });

    this.y = top - bandH - 26;
    const meta = [
      ['Generated', formatDate(new Date())],
      ...(generatedBy ? [['Prepared by', generatedBy]] : []),
      ['Classification', classification || 'Internal'],
    ];
    let mx = MARGIN;
    for (const [k, v] of meta) {
      this.text(k.toUpperCase(), mx, this.y, { size: 7, bold: true, color: INK3 });
      this.text(v, mx, this.y - 12, { size: 9.5, color: INK });
      mx += Math.max(120, this.textWidth(v, 9.5) + 30);
    }
    this.y -= 34;
  }

  sectionTitle(title, note) {
    this.ensure(60);
    this.page.drawRectangle({ x: MARGIN, y: this.y - 3, width: 3, height: 14, color: this.accent });
    this.text(title, MARGIN + 10, this.y, { size: 12.5, bold: true });
    this.y -= 14;
    if (note) {
      this.text(note, MARGIN + 10, this.y, { size: 8.5, color: INK3 });
      this.y -= 12;
    }
    this.y -= 6;
  }

  summary(items) {
    if (!items?.length) return;
    this.sectionTitle('At a glance');
    const perRow = this.opts.orientation === 'landscape' ? 6 : 4;
    const gap = 8;
    const w = (this.width - gap * (perRow - 1)) / perRow;
    const h = 50;
    for (let i = 0; i < items.length; i += perRow) {
      this.ensure(h + 8);
      items.slice(i, i + perRow).forEach((it, j) => {
        const x = MARGIN + j * (w + gap);
        const color = SEVERITY[it.tone] || this.accent;
        this.page.drawRectangle({ x, y: this.y - h, width: w, height: h, color: tint(color, 0.93), borderColor: tint(color, 0.7), borderWidth: 0.6 });
        this.page.drawRectangle({ x, y: this.y - h, width: 3, height: h, color });
        this.text(String(it.value), x + 10, this.y - 24, { size: 16, bold: true, color: INK });
        this.text(this.wrap(it.label, w - 16, 8)[0], x + 10, this.y - 39, { size: 8, color: INK2 });
      });
      this.y -= h + gap;
    }
    this.y -= 12;
  }

  findings(rows) {
    this.sectionTitle('Key findings', 'What the figures in this report mean');
    if (!rows.length) {
      this.text('Nothing stands out for this period.', MARGIN + 10, this.y, { size: 9.5, color: INK2 });
      this.y -= 22;
      return;
    }
    for (const r of rows) {
      const sev = String(r.severity || 'info').toLowerCase();
      const color = SEVERITY[sev] || SEVERITY.info;
      const lines = this.wrap(r.finding, this.width - 92, 9.5, { maxLines: 6 });
      const h = Math.max(24, lines.length * 12.5 + 11);
      this.ensure(h + 6);
      this.page.drawRectangle({ x: MARGIN, y: this.y - h + 8, width: this.width, height: h, color: tint(color, 0.94) });
      this.page.drawRectangle({ x: MARGIN, y: this.y - h + 8, width: 3, height: h, color });
      const pill = sev.toUpperCase();
      const pw = this.textWidth(pill, 7, true) + 12;
      this.page.drawRectangle({ x: MARGIN + 12, y: this.y - 7, width: pw, height: 12, color });
      this.text(pill, MARGIN + 18, this.y - 3.5, { size: 7, bold: true, color: WHITE });
      lines.forEach((l, i) => this.text(l, MARGIN + 86, this.y - 3 - i * 12.5, { size: 9.5 }));
      this.y -= h + 6;
    }
    this.y -= 10;
  }

  table({ title, note, headers, rows, labels = {} }) {
    this.sectionTitle(title, note);
    if (!rows.length) {
      this.ensure(30);
      this.page.drawRectangle({ x: MARGIN, y: this.y - 16, width: this.width, height: 24, color: ZEBRA });
      this.text('No data for this period.', MARGIN + 10, this.y - 7, { size: 9, color: INK3 });
      this.y -= 40;
      return;
    }
    const size = headers.length > 7 ? 7.5 : 8.5;
    const pad = 6;
    const numeric = headers.map((h) => h === 'total'
      || (!/(^id$|_id$|Id$)/.test(h) && rows.every((r) => r[h] === null || r[h] === undefined || r[h] === '' || isNumeric(r[h]))));
    const cells = rows.map((r) => headers.map((h) => formatCell(h, r[h])));
    const heads = headers.map((h) => labels[h] || humanize(h));

    // A "total" column gets an inline bar; a totals row when it adds up.
    const barCol = headers.findIndex((h) => h === 'total');
    const max = barCol >= 0 ? Math.max(...rows.map((r) => Number(r.total) || 0), 1) : 0;
    const barW = barCol >= 0 && headers.length <= 4 ? Math.min(150, this.width * 0.28) : 0;

    // Column widths: what the content needs, scaled to the page.
    const need = headers.map((h, i) => {
      const longest = Math.max(this.textWidth(heads[i], size, true), ...cells.slice(0, 200).map((c) => Math.min(this.textWidth(c[i], size), 260)));
      return Math.max(38, longest + pad * 2);
    });
    const avail = this.width - barW;
    const sum = need.reduce((a, b) => a + b, 0);
    let widths;
    if (sum <= avail) {
      // Spare room goes to the text columns (or to all when every column is a number).
      const growable = need.map((_, i) => !numeric[i] || numeric.every(Boolean));
      const growSum = need.reduce((a, n, i) => a + (growable[i] ? n : 0), 0) || 1;
      widths = need.map((n, i) => (growable[i] ? n + ((avail - sum) * n) / growSum : n));
    } else {
      // Too wide: numbers keep what they need, text columns share the rest.
      const fixed = need.reduce((a, n, i) => a + (numeric[i] ? n : 0), 0);
      const textNeed = sum - fixed || 1;
      const room = Math.max(avail - fixed, avail * 0.4);
      widths = need.map((n, i) => (numeric[i] ? n : (n * room) / textNeed));
      const total = widths.reduce((a, b) => a + b, 0);
      widths = widths.map((w) => (w * avail) / total);
    }
    const grand = barCol >= 0 ? rows.reduce((a, row2) => a + (Number(row2.total) || 0), 0) || 1 : 1;

    const drawHead = () => {
      const h = 22;
      this.page.drawRectangle({ x: MARGIN, y: this.y - h + 7, width: this.width, height: h, color: this.accent });
      let x = MARGIN;
      heads.forEach((t, i) => {
        const label = this.wrap(t, widths[i] - pad * 2, size, { bold: true, maxLines: 1 })[0];
        const tw = this.textWidth(label, size, true);
        this.text(label, numeric[i] ? x + widths[i] - pad - tw : x + pad, this.y - 7, { size, bold: true, color: WHITE });
        x += widths[i];
      });
      if (barW) this.text('Share', x + pad, this.y - 7, { size, bold: true, color: WHITE });
      this.y -= h;
    };

    this.ensure(60);
    drawHead();
    cells.forEach((row, r) => {
      const wrapped = row.map((c, i) => (numeric[i] ? [c] : this.wrap(c, widths[i] - pad * 2, size, { maxLines: 3 })));
      const lines = Math.max(...wrapped.map((w) => w.length));
      const h = lines * (size + 3) + 8;
      if (this.ensure(h)) drawHead();
      if (r % 2 === 1) this.page.drawRectangle({ x: MARGIN, y: this.y - h + 7, width: this.width, height: h, color: ZEBRA });
      let x = MARGIN;
      wrapped.forEach((ls, i) => {
        ls.forEach((l, k) => {
          const tw = this.textWidth(l, size);
          this.text(l, numeric[i] ? x + widths[i] - pad - tw : x + pad, this.y - 6 - k * (size + 3), { size, color: INK });
        });
        x += widths[i];
      });
      if (barW) {
        const v = Number(rows[r].total) || 0;
        const bw = Math.max(1, (barW - pad * 2 - 30) * (v / max));
        this.page.drawRectangle({ x: x + pad, y: this.y - 8, width: barW - pad * 2 - 30, height: 6, color: tint(this.accent, 0.85) });
        this.page.drawRectangle({ x: x + pad, y: this.y - 8, width: bw, height: 6, color: this.accent });
        const pct = `${Math.round((v / grand) * 100)}%`;
        this.text(pct, x + barW - pad - this.textWidth(pct, 7.5), this.y - 8, { size: 7.5, color: INK2 });
      }
      this.y -= h;
      this.page.drawLine({ start: { x: MARGIN, y: this.y + 7 }, end: { x: MARGIN + this.width, y: this.y + 7 }, thickness: 0.4, color: LINE });
    });

    // Totals row for additive columns.
    const additive = headers.map((h, i) => numeric[i] && /^(total|count|disposed|totalBytes|documentCount|objectCount)$/.test(h));
    if (rows.length > 1 && additive.some(Boolean)) {
      const h = 20;
      this.ensure(h);
      this.page.drawRectangle({ x: MARGIN, y: this.y - h + 7, width: this.width, height: h, color: tint(this.accent, 0.9) });
      let x = MARGIN;
      headers.forEach((key, i) => {
        if (i === 0) this.text('Total', x + pad, this.y - 6, { size, bold: true });
        else if (additive[i]) {
          const t = formatCell(key, rows.reduce((a, row2) => a + (Number(row2[key]) || 0), 0));
          this.text(t, x + widths[i] - pad - this.textWidth(t, size, true), this.y - 6, { size, bold: true });
        }
        x += widths[i];
      });
      this.y -= h;
    }
    this.y -= 18;
  }

  async signOff(signature) {
    this.newPage();
    this.sectionTitle('Sign-off');
    this.text('I confirm that this report was produced from the records system and reflects its contents at the time shown.', MARGIN + 10, this.y, { size: 9.5, color: INK2 });
    this.y -= 40;
    const boxW = Math.min(300, this.width);
    try {
      const img = signature.contentType?.includes('png') ? await this.pdf.embedPng(signature.buffer) : await this.pdf.embedJpg(signature.buffer);
      const h = 54;
      const w = Math.min(boxW - 20, h * (img.width / img.height));
      this.page.drawImage(img, { x: MARGIN + 10, y: this.y - h, width: w, height: h });
    } catch {
      // The signature line and name still stand.
    }
    this.y -= 62;
    this.page.drawLine({ start: { x: MARGIN + 10, y: this.y }, end: { x: MARGIN + 10 + boxW, y: this.y }, thickness: 0.8, color: INK2 });
    this.y -= 14;
    this.text(signature.signedBy, MARGIN + 10, this.y, { size: 10.5, bold: true });
    this.y -= 13;
    this.text(`Signed ${formatDate(new Date())}`, MARGIN + 10, this.y, { size: 9, color: INK2 });
  }

  footers() {
    const { branding, title, classification } = this.opts;
    const total = this.pages.length;
    this.pages.forEach((p, i) => {
      this.page = p;
      const y = MARGIN - 18;
      p.drawLine({ start: { x: MARGIN, y: y + 12 }, end: { x: this.size[0] - MARGIN, y: y + 12 }, thickness: 0.5, color: LINE });
      const left = `${branding?.name ? `${branding.name}  ·  ` : ''}${title}  ·  ${classification || 'Internal'}`;
      this.text(this.wrap(left, this.width - 90, 7.5, { maxLines: 1 })[0], MARGIN, y, { size: 7.5, color: INK3 });
      const right = `Page ${i + 1} of ${total}`;
      this.text(right, this.size[0] - MARGIN - this.textWidth(right, 7.5, true), y, { size: 7.5, bold: true, color: INK2 });
    });
  }
}

/**
 * @param {string} title
 * @param {Array<{title:string, headers:string[], rows:object[], note?:string, labels?:object}>} sections
 *   A section whose headers are ['severity', 'finding'] is drawn as key findings.
 * @param {object} [opts] { branding, logo, signature, subtitle, generatedBy, classification, orientation, summary:[{label,value,tone}] }
 */
async function buildPdfReport(title, sections, opts = {}) {
  const pdf = await PDFDocument.create();
  pdf.setTitle(title);
  if (opts.branding?.name) pdf.setAuthor(opts.branding.name);
  pdf.setCreator('Docsecure EDMS');
  const fonts = { regular: await pdf.embedFont(StandardFonts.Helvetica), bold: await pdf.embedFont(StandardFonts.HelveticaBold) };
  const b = new ReportBuilder(pdf, fonts, { ...opts, title });
  b.newPage();
  await b.header();
  b.summary(opts.summary);
  for (const s of sections) {
    if (s.headers.length === 2 && s.headers[0] === 'severity' && s.headers[1] === 'finding') b.findings(s.rows);
    else b.table(s);
  }
  if (opts.signature) await b.signOff(opts.signature);
  b.footers();
  return Buffer.from(await pdf.save());
}

module.exports = { buildPdfReport, formatBytes, humanize };
