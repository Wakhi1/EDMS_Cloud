/**
 * services/ocr.service.js
 * Extracts searchable text from an uploaded file before it's encrypted,
 * so `document_versions.ocr_text` (MEDIUMTEXT, FULLTEXT-indexed — see
 * database/pspf_edms_schema.sql) can be populated. Dispatches by mimetype:
 *
 *   image/*                                              -> OCR (also yields a confidence score)
 *   application/pdf                                       -> pdf-parse text layer; a scanned/image-only
 *                                                            PDF (no text layer) is OCR'd page by page
 *   .docx (wordprocessingml.document)                     -> mammoth (native text)
 *   .xlsx / .xls (spreadsheetml.sheet, ms-excel)           -> xlsx/SheetJS (cell text, all sheets)
 *   anything else                                         -> no extraction, text stays null
 *
 * Which OCR engine runs is the `ocr_engine` system setting (Settings → OCR
 * & scanning), in the `ocr_language` language(s):
 *
 *   builtin -> Tesseract.js in this process. Scanned PDFs are rendered to
 *              images first (pdf-parse's getScreenshot, up to
 *              OCR_MAX_PDF_PAGES pages).
 *   naps2   -> NAPS2 does the OCR. Documents scanned in-app arrive as
 *              searchable PDFs already (the scan bridge runs NAPS2 with
 *              --enableocr), so their text layer is simply read. For
 *              anything else that needs OCR, NAPS2.Console on THIS server
 *              is used when installed (NAPS2_CONSOLE_PATH); without it the
 *              built-in engine is the fallback, so text is never lost just
 *              because NAPS2 lives only on the scanning PCs.
 *
 * Extraction must never block document registration: every extractor is
 * wrapped so a failure logs a warning and resolves to `{ text: null,
 * confidence: null }` rather than throwing.
 */
const fs = require('fs');
const fsp = require('fs/promises');
const os = require('os');
const path = require('path');
const crypto = require('crypto');
const { execFile } = require('child_process');
const { createWorker } = require('tesseract.js');
const { PDFParse } = require('pdf-parse');
const mammoth = require('mammoth');
const XLSX = require('xlsx');
const { getSetting } = require('./settings.service');
const logger = require('../config/logger');

const TESSDATA_CACHE_PATH = path.join(__dirname, '..', 'tessdata');

const DOCX_MIME = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
const XLSX_MIME = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
const XLS_MIME = 'application/vnd.ms-excel';

const OCR_ENGINES = ['builtin', 'naps2'];
/** Tesseract/NAPS2 language codes: three letters, optionally joined with '+' (e.g. "eng+por"). */
const OCR_LANGUAGE_PATTERN = /^[a-z]{3}(_[a-z]{3,4})?(\+[a-z]{3}(_[a-z]{3,4})?)*$/;

const NAPS2_TIMEOUT_MS = 5 * 60 * 1000;
const DEFAULT_NAPS2_PATHS = [
  'C:\\Program Files\\NAPS2\\NAPS2.Console.exe',
  'C:\\Program Files (x86)\\NAPS2\\NAPS2.Console.exe',
  '/usr/bin/naps2',
  '/Applications/NAPS2.app/Contents/MacOS/NAPS2',
];

function maxPdfPages() {
  const n = Number.parseInt(process.env.OCR_MAX_PDF_PAGES, 10);
  return Number.isInteger(n) && n > 0 ? n : 20;
}

/** Current engine + language from system_settings, falling back to built-in English. */
async function getOcrConfig() {
  try {
    const [engine, language] = await Promise.all([getSetting('ocr_engine', 'builtin'), getSetting('ocr_language', 'eng')]);
    return {
      engine: OCR_ENGINES.includes(engine) ? engine : 'builtin',
      language: OCR_LANGUAGE_PATTERN.test(language || '') ? language : 'eng',
    };
  } catch {
    return { engine: 'builtin', language: 'eng' };
  }
}

/** NAPS2.Console on this server, if installed — NAPS2_CONSOLE_PATH wins over the default install locations. */
function naps2ConsolePath() {
  const candidates = process.env.NAPS2_CONSOLE_PATH ? [process.env.NAPS2_CONSOLE_PATH] : DEFAULT_NAPS2_PATHS;
  return candidates.find((p) => fs.existsSync(p)) || null;
}

/**
 * pdf-parse separates pages with "-- N of M --" markers, so an image-only
 * PDF still yields non-empty text — strip them before deciding whether the
 * PDF has a real text layer.
 */
function stripPageMarkers(text) {
  return (text || '').replace(/^\s*-- \d+ of \d+ --\s*$/gm, '').trim();
}

async function withTesseract(language, fn) {
  await fsp.mkdir(TESSDATA_CACHE_PATH, { recursive: true });
  const worker = await createWorker(language, 1, { cachePath: TESSDATA_CACHE_PATH });
  try {
    return await fn(worker);
  } finally {
    await worker.terminate();
  }
}

async function builtinOcrImages(images, language) {
  return withTesseract(language, async (worker) => {
    const texts = [];
    const confidences = [];
    for (const image of images) {
      // eslint-disable-next-line no-await-in-loop
      const { data } = await worker.recognize(image);
      if (data.text && data.text.trim()) texts.push(data.text.trim());
      if (typeof data.confidence === 'number') confidences.push(data.confidence);
    }
    const text = texts.join('\n\n').trim();
    const confidence = confidences.length ? confidences.reduce((a, b) => a + b, 0) / confidences.length : null;
    return { text: text || null, confidence };
  });
}

/** Renders a PDF's pages to PNGs (capped at OCR_MAX_PDF_PAGES) for the built-in engine. */
async function renderPdfPages(buffer) {
  const parser = new PDFParse({ data: buffer });
  try {
    const result = await parser.getScreenshot({ scale: 2, first: maxPdfPages(), imageDataUrl: false, imageBuffer: true });
    return result.pages.map((p) => Buffer.from(p.data));
  } finally {
    await parser.destroy();
  }
}

/**
 * Runs NAPS2.Console on this server: imports the file, OCRs it, and writes
 * a searchable PDF whose text layer is then read back. NAPS2 reports no
 * confidence score, so confidence is null.
 */
async function naps2Ocr(consolePath, buffer, extension, language) {
  const dir = await fsp.mkdtemp(path.join(os.tmpdir(), 'edms-ocr-'));
  const input = path.join(dir, `in-${crypto.randomUUID()}${extension}`);
  const output = path.join(dir, 'out.pdf');
  try {
    await fsp.writeFile(input, buffer);
    await new Promise((resolve, reject) => {
      execFile(
        consolePath,
        // -n 0: import only, no scan (otherwise NAPS2 demands a scanner device).
        ['-i', input, '-o', output, '-n', '0', '--enableocr', '--ocrlang', language, '-f'],
        { timeout: NAPS2_TIMEOUT_MS, windowsHide: true },
        (err, stdout, stderr) => (err ? reject(new Error(`NAPS2 OCR failed: ${(stderr || stdout || err.message).trim().slice(0, 300)}`)) : resolve())
      );
    });
    const parser = new PDFParse({ data: await fsp.readFile(output) });
    try {
      const text = stripPageMarkers((await parser.getText()).text);
      return { text: text || null, confidence: null };
    } finally {
      await parser.destroy();
    }
  } finally {
    await fsp.rm(dir, { recursive: true, force: true }).catch(() => {});
  }
}

let warnedNoServerNaps2 = false;

/** OCR with the configured engine. [source] is an image buffer or, with isPdf, a scanned PDF. */
async function ocr(buffer, { isPdf, extension }) {
  const { engine, language } = await getOcrConfig();
  if (engine === 'naps2') {
    const consolePath = naps2ConsolePath();
    if (consolePath) return naps2Ocr(consolePath, buffer, isPdf ? '.pdf' : extension, language);
    if (!warnedNoServerNaps2) {
      warnedNoServerNaps2 = true;
      logger.warn('OCR engine is NAPS2 but NAPS2.Console is not installed on this server — using the built-in engine for server-side OCR. In-app scans are still OCR\'d by NAPS2 on the scanning PC.');
    }
  }
  const images = isPdf ? await renderPdfPages(buffer) : [buffer];
  return builtinOcrImages(images, language);
}

async function extractPdfText(buffer, { ocrScanned }) {
  const parser = new PDFParse({ data: buffer });
  let text;
  try {
    text = stripPageMarkers((await parser.getText()).text);
  } finally {
    await parser.destroy();
  }
  if (text) return { text, confidence: null };
  if (!ocrScanned) return { text: null, confidence: null };
  return ocr(buffer, { isPdf: true });
}

async function extractDocxText(buffer) {
  const result = await mammoth.extractRawText({ buffer });
  const text = (result.value || '').trim();
  return { text: text || null, confidence: null };
}

async function extractXlsxText(buffer) {
  const workbook = XLSX.read(buffer, { type: 'buffer' });
  const parts = workbook.SheetNames.map((name) => XLSX.utils.sheet_to_csv(workbook.Sheets[name]));
  const text = parts.join('\n').trim();
  return { text: text || null, confidence: null };
}

/**
 * [options.ocr] false reads only text that's already in the file (PDF text
 * layer, DOCX, XLSX, plain text) and never runs OCR — for cheap first-pass
 * classification where registerDocument will run the full extraction anyway.
 *
 * @returns {Promise<{text: string|null, confidence: number|null}>}
 */
async function extractText(buffer, mimetype, originalname, { ocr: runOcr = true } = {}) {
  try {
    if (mimetype && mimetype.startsWith('image/')) {
      if (!runOcr) return { text: null, confidence: null };
      return await ocr(buffer, { isPdf: false, extension: path.extname(originalname || '') || '.png' });
    }
    if (mimetype === 'application/pdf') {
      return await extractPdfText(buffer, { ocrScanned: runOcr });
    }
    if (mimetype === DOCX_MIME) {
      return await extractDocxText(buffer);
    }
    if (mimetype === XLSX_MIME || mimetype === XLS_MIME) {
      return await extractXlsxText(buffer);
    }
    if (mimetype === 'text/plain') {
      const text = buffer.toString('utf8').trim();
      return { text: text || null, confidence: null };
    }
    return { text: null, confidence: null };
  } catch (err) {
    logger.warn('Text extraction failed', { originalname, mimetype, error: err.message });
    return { text: null, confidence: null };
  }
}

/** Page cap for background OCR jobs (much higher than the inline OCR_MAX_PDF_PAGES). */
function maxJobPdfPages() {
  const n = Number.parseInt(process.env.OCR_JOB_MAX_PDF_PAGES, 10);
  return Number.isInteger(n) && n > 0 ? n : 500;
}

/**
 * Full text extraction for a background OCR job, page by page so progress
 * can be reported: onProgress({ pagesDone, pagesTotal }) after each page.
 * A PDF's own text layer is used when it has one, unless [force] — then
 * every page is OCR'd (for PDFs that mix typed and scanned pages).
 * Office/plain-text files are read directly.
 *
 * @returns {Promise<{text: string|null, confidence: number|null, pagesTotal: number}>}
 */
async function ocrForJob(buffer, mimetype, originalname, { onProgress = () => {}, force = false, maxPages = maxJobPdfPages() } = {}) {
  const isPdf = mimetype === 'application/pdf';
  const isImage = Boolean(mimetype && mimetype.startsWith('image/'));
  if (!isPdf && !isImage) {
    const r = await extractText(buffer, mimetype, originalname, { ocr: false });
    await onProgress({ pagesDone: 1, pagesTotal: 1 });
    return { ...r, pagesTotal: 1 };
  }

  const { engine, language } = await getOcrConfig();
  if (isImage) {
    await onProgress({ pagesDone: 0, pagesTotal: 1 });
    const r = await ocr(buffer, { isPdf: false, extension: path.extname(originalname || '') || '.png' });
    await onProgress({ pagesDone: 1, pagesTotal: 1 });
    return { ...r, pagesTotal: 1 };
  }

  const parser = new PDFParse({ data: buffer });
  try {
    const info = await parser.getInfo();
    const pagesTotal = Math.min(info.total || 1, maxPages);
    await onProgress({ pagesDone: 0, pagesTotal });
    if (!force) {
      const text = stripPageMarkers((await parser.getText()).text);
      if (text) {
        await onProgress({ pagesDone: pagesTotal, pagesTotal });
        return { text, confidence: null, pagesTotal };
      }
    }
    if (engine === 'naps2' && naps2ConsolePath()) {
      const r = await naps2Ocr(naps2ConsolePath(), buffer, '.pdf', language);
      await onProgress({ pagesDone: pagesTotal, pagesTotal });
      return { ...r, pagesTotal };
    }
    return await withTesseract(language, async (worker) => {
      const texts = [];
      const confidences = [];
      for (let page = 1; page <= pagesTotal; page += 1) {
        // One page rendered and recognised at a time: steady memory use on long scans.
        // eslint-disable-next-line no-await-in-loop
        const shot = await parser.getScreenshot({ partial: [page], scale: 2, imageDataUrl: false, imageBuffer: true });
        const image = shot.pages[0] && shot.pages[0].data;
        if (image) {
          // eslint-disable-next-line no-await-in-loop
          const { data } = await worker.recognize(Buffer.from(image));
          if (data.text && data.text.trim()) texts.push(data.text.trim());
          if (typeof data.confidence === 'number') confidences.push(data.confidence);
        }
        // eslint-disable-next-line no-await-in-loop
        await onProgress({ pagesDone: page, pagesTotal });
      }
      const text = texts.join('\n\n').trim();
      const confidence = confidences.length ? confidences.reduce((x, y) => x + y, 0) / confidences.length : null;
      return { text: text || null, confidence, pagesTotal };
    });
  } finally {
    await parser.destroy();
  }
}

/** True for files OCR can add text to (scans and images). */
function isOcrable(mimetype) {
  return mimetype === 'application/pdf' || Boolean(mimetype && mimetype.startsWith('image/'));
}

module.exports = { extractText, ocrForJob, isOcrable, getOcrConfig, naps2ConsolePath, OCR_ENGINES, OCR_LANGUAGE_PATTERN };
