#!/usr/bin/env node
/**
 * local-agent/scan-bridge.js
 * Lets the EDMS (in the browser or desktop app) scan from a scanner or
 * multifunction printer attached to THIS PC, without leaving the app. A
 * web page can't talk to a scanner itself, so this small service listens
 * on 127.0.0.1 only and drives NAPS2 (https://www.naps2.com) through its
 * command line, NAPS2.Console.exe:
 *
 *   GET  /status                 -> is NAPS2 installed, is a scan running
 *   GET  /devices?driver=wia     -> scanner names (NAPS2 --listdevices)
 *   POST /scan  {driver, device, source, dpi, bitDepth, pageSize, ocr, ocrLang}
 *                                -> the scanned pages as one PDF; with ocr,
 *                                   a searchable PDF (NAPS2 --enableocr)
 *   POST /scan  {..., format: 'images'}
 *                                -> JSON {pages: [base64 JPEG, ...]} — one image
 *                                   per page, for the app's preview / page
 *                                   correction step (no OCR yet)
 *   POST /pdf   {pages: [base64 JPEG/PNG], ocr, ocrLang}
 *                                -> the corrected pages as one PDF (NAPS2
 *                                   import, optionally made searchable)
 *
 * The app then uploads that PDF through its normal upload flow, under the
 * signed-in user's own session — this bridge never sees EDMS credentials.
 *
 * Only pages served from ALLOWED_ORIGINS (plus localhost) may use it, so an
 * unrelated website open in the same browser can't trigger a scan.
 *
 * Long-running by design (unlike agent.js): start it at sign-in — see
 * run-scan-bridge.ps1 and README.md. It must run in the signed-in user's
 * session, not as a service: WIA/TWAIN scanner drivers need the desktop.
 *
 * Requires Node.js 18 or later and NAPS2 7 or later. No npm install needed.
 */
const http = require('http');
const fs = require('fs');
const fsp = require('fs/promises');
const os = require('os');
const path = require('path');
const { execFile } = require('child_process');

const VERSION = '1.1.0';
const MAX_PDF_BODY = 300 * 1024 * 1024;
const MAX_PAGES = 500;
const SCAN_TIMEOUT_MS = 10 * 60 * 1000;
const LIST_TIMEOUT_MS = 20 * 1000;

const DRIVERS = ['wia', 'twain', 'escl'];
const SOURCES = ['glass', 'feeder', 'duplex'];
const BIT_DEPTHS = ['color', 'gray', 'bw'];
const PAGE_SIZES = ['a4', 'a5', 'a3', 'letter', 'legal', 'b5'];
const OCR_LANG = /^[a-z]{3}(_[a-z]{3,4})?(\+[a-z]{3}(_[a-z]{3,4})?)*$/;
const LOCAL_ORIGIN = /^https?:\/\/(localhost|127\.0\.0\.1|\[::1\])(:\d+)?$/i;

let busy = false;

function naps2Path() {
  const candidates = process.env.NAPS2_PATH
    ? [process.env.NAPS2_PATH]
    : ['C:\\Program Files\\NAPS2\\NAPS2.Console.exe', 'C:\\Program Files (x86)\\NAPS2\\NAPS2.Console.exe'];
  return candidates.find((p) => fs.existsSync(p)) || null;
}

function allowedOrigins() {
  return (process.env.ALLOWED_ORIGINS || '')
    .split(',')
    .map((o) => o.trim().replace(/\/+$/, ''))
    .filter(Boolean);
}

function originAllowed(origin) {
  // No Origin header = not a browser page (e.g. curl on this PC) — allowed,
  // since anything already running locally could drive NAPS2 directly anyway.
  if (!origin) return true;
  return LOCAL_ORIGIN.test(origin) || allowedOrigins().includes(origin);
}

function corsHeaders(origin) {
  if (!origin) return {};
  return {
    'Access-Control-Allow-Origin': origin,
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
    'Access-Control-Expose-Headers': 'Content-Disposition, X-Scan-Ocr',
    // Chrome's Private Network Access: a public site calling 127.0.0.1 must be explicitly allowed.
    'Access-Control-Allow-Private-Network': 'true',
    'Access-Control-Max-Age': '600',
    Vary: 'Origin',
  };
}

function sendJson(res, status, body, origin) {
  res.writeHead(status, { 'Content-Type': 'application/json', ...corsHeaders(origin) });
  res.end(JSON.stringify(body));
}

/**
 * [partialOnTimeout]: hitting the timeout returns what NAPS2 printed so far
 * instead of failing — for device listing, where network (eSCL) discovery
 * keeps searching well past the point it has found what's on the network.
 */
function runNaps2(args, timeout, { partialOnTimeout = false } = {}) {
  const exe = naps2Path();
  if (!exe) return Promise.reject(new Error('NAPS2 is not installed on this PC. Install it from https://www.naps2.com, or set NAPS2_PATH in .env.'));
  return new Promise((resolve, reject) => {
    execFile(exe, args, { timeout, windowsHide: true, maxBuffer: 4 * 1024 * 1024 }, (err, stdout, stderr) => {
      const output = `${stdout || ''}\n${stderr || ''}`.trim();
      if (err && err.killed && partialOnTimeout) return resolve((stdout || '').trim());
      if (err && err.killed) return reject(new Error('The scanner did not finish in time.'));
      // NAPS2.Console can exit 0 on a failed scan, so callers check their own
      // output too; a non-zero exit is always an error.
      if (err) return reject(new Error(output || err.message));
      return resolve(output);
    });
  });
}

function readJsonBody(req, limit = 10_000) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.setEncoding('utf8');
    req.on('data', (chunk) => {
      raw += chunk;
      if (raw.length > limit) {
        reject(new Error('Request too large'));
        req.destroy();
      }
    });
    req.on('end', () => {
      try {
        resolve(raw ? JSON.parse(raw) : {});
      } catch {
        reject(new Error('Invalid JSON'));
      }
    });
    req.on('error', reject);
  });
}

/** Turns the app's scan request into NAPS2.Console arguments — whitelisted values only. */
function scanArgs(body, outputPath) {
  const driver = DRIVERS.includes(body.driver) ? body.driver : 'wia';
  const args = ['-o', outputPath, '--noprofile', '--driver', driver, '-f'];
  if (body.device) {
    const device = String(body.device);
    if (device.length > 200) throw new Error('Device name too long');
    args.push('--device', device);
  }
  if (body.source) {
    if (!SOURCES.includes(body.source)) throw new Error(`Paper source must be one of: ${SOURCES.join(', ')}`);
    args.push('--source', body.source);
  }
  if (body.dpi !== undefined && body.dpi !== null) {
    const dpi = Number(body.dpi);
    if (!Number.isInteger(dpi) || dpi < 75 || dpi > 1200) throw new Error('Resolution must be between 75 and 1200 dpi');
    args.push('--dpi', String(dpi));
  }
  if (body.bitDepth) {
    if (!BIT_DEPTHS.includes(body.bitDepth)) throw new Error(`Colour must be one of: ${BIT_DEPTHS.join(', ')}`);
    args.push('--bitdepth', body.bitDepth);
  }
  if (body.pageSize) {
    if (!PAGE_SIZES.includes(body.pageSize)) throw new Error(`Page size must be one of: ${PAGE_SIZES.join(', ')}`);
    args.push('--pagesize', body.pageSize);
  }
  if (body.format === 'images') {
    // Page images for the app's preview step; OCR runs later, on /pdf.
    args.push('--jpegquality', '92', '--disableocr');
    return args;
  }
  args.push(...ocrArgs(body));
  return args;
}

function ocrArgs(body) {
  if (!body.ocr) return ['--disableocr'];
  const lang = body.ocrLang || 'eng';
  if (!OCR_LANG.test(lang)) throw new Error('Invalid OCR language');
  return ['--enableocr', '--ocrlang', lang];
}

function ocrHint(body, err) {
  return body.ocr && /ocr|tesseract|language/i.test(err.message)
    ? ` — the OCR language may not be installed; run: "${naps2Path()}" --install ocr-${String(body.ocrLang || 'eng').split('+')[0]}`
    : '';
}

/** Page images NAPS2 wrote to [dir], in page order. */
async function pageImages(dir) {
  const names = (await fsp.readdir(dir)).filter((n) => /^page-.*\.(jpe?g|png)$/i.test(n));
  names.sort((a, b) => a.localeCompare(b, undefined, { numeric: true }));
  return Promise.all(names.map((n) => fsp.readFile(path.join(dir, n))));
}

async function handleScan(req, res, origin) {
  if (busy) return sendJson(res, 409, { ok: false, message: 'A scan is already running on this PC.' }, origin);

  let body;
  try {
    body = await readJsonBody(req);
  } catch (err) {
    return sendJson(res, 400, { ok: false, message: err.message }, origin);
  }

  const images = body.format === 'images';
  const dir = await fsp.mkdtemp(path.join(os.tmpdir(), 'edms-scan-'));
  const output = path.join(dir, images ? 'page-$(nnnn).jpg' : 'scan.pdf');
  busy = true;
  try {
    let args;
    try {
      args = scanArgs(body, output);
    } catch (err) {
      return sendJson(res, 400, { ok: false, message: err.message }, origin);
    }

    const log = await runNaps2(args, SCAN_TIMEOUT_MS).catch((err) => {
      throw new Error(`${err.message}${ocrHint(body, err)}`);
    });
    if (images) {
      const pages = await pageImages(dir);
      if (!pages.length) {
        const detail = log ? ` NAPS2 said: ${log.slice(0, 400)}` : '';
        return sendJson(res, 422, { ok: false, message: `No pages were scanned — check the scanner is on and has paper.${detail}` }, origin);
      }
      sendJson(res, 200, { ok: true, format: 'images', dpi: Number(body.dpi) || null, pages: pages.map((p) => p.toString('base64')) }, origin);
      console.log(`[${new Date().toISOString()}] Scanned ${pages.length} page image(s) for preview`);
      return undefined;
    }
    if (!fs.existsSync(output)) {
      const detail = log ? ` NAPS2 said: ${log.slice(0, 400)}` : '';
      return sendJson(res, 422, { ok: false, message: `No pages were scanned — check the scanner is on and has paper.${detail}` }, origin);
    }

    const pdf = await fsp.readFile(output);
    const name = `scan-${new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19)}.pdf`;
    res.writeHead(200, {
      'Content-Type': 'application/pdf',
      'Content-Length': pdf.length,
      'Content-Disposition': `attachment; filename="${name}"`,
      'X-Scan-Ocr': body.ocr ? 'naps2' : 'none',
      ...corsHeaders(origin),
    });
    res.end(pdf);
    console.log(`[${new Date().toISOString()}] Scanned ${name} (${pdf.length} bytes${body.ocr ? ', OCR' : ''})`);
    return undefined;
  } catch (err) {
    console.error(`[${new Date().toISOString()}] Scan failed: ${err.message}`);
    return sendJson(res, 500, { ok: false, message: err.message }, origin);
  } finally {
    busy = false;
    await fsp.rm(dir, { recursive: true, force: true }).catch(() => {});
  }
}

/**
 * POST /pdf — the pages the user reviewed (rotated, cropped, reordered...)
 * back into one PDF through NAPS2's import (-n 0 = import only, no scan),
 * searchable when ocr is set.
 */
async function handlePdf(req, res, origin) {
  if (busy) return sendJson(res, 409, { ok: false, message: 'A scan is already running on this PC.' }, origin);
  let body;
  try {
    body = await readJsonBody(req, MAX_PDF_BODY);
  } catch (err) {
    return sendJson(res, 400, { ok: false, message: err.message }, origin);
  }
  const pages = Array.isArray(body.pages) ? body.pages : [];
  if (!pages.length) return sendJson(res, 400, { ok: false, message: 'No pages sent' }, origin);
  if (pages.length > MAX_PAGES) return sendJson(res, 400, { ok: false, message: `At most ${MAX_PAGES} pages` }, origin);
  let ocr;
  try {
    ocr = ocrArgs(body);
  } catch (err) {
    return sendJson(res, 400, { ok: false, message: err.message }, origin);
  }

  const dir = await fsp.mkdtemp(path.join(os.tmpdir(), 'edms-pdf-'));
  busy = true;
  try {
    const files = [];
    for (let i = 0; i < pages.length; i += 1) {
      const bytes = Buffer.from(String(pages[i]), 'base64');
      // PNG starts 0x89 'P'; anything else must be a JPEG (FF D8).
      const png = bytes[0] === 0x89 && bytes[1] === 0x50;
      if (!png && !(bytes[0] === 0xff && bytes[1] === 0xd8)) throw new Error(`Page ${i + 1} is not a JPEG or PNG image`);
      const file = path.join(dir, `in-${String(i + 1).padStart(4, '0')}.${png ? 'png' : 'jpg'}`);
      await fsp.writeFile(file, bytes);
      files.push(file);
    }
    const output = path.join(dir, 'document.pdf');
    await runNaps2(['-i', files.join(';'), '-n', '0', '-o', output, '-f', ...ocr], SCAN_TIMEOUT_MS).catch((err) => {
      throw new Error(`${err.message}${ocrHint(body, err)}`);
    });
    if (!fs.existsSync(output)) throw new Error('NAPS2 did not produce a PDF.');
    const pdf = await fsp.readFile(output);
    res.writeHead(200, {
      'Content-Type': 'application/pdf',
      'Content-Length': pdf.length,
      'X-Scan-Ocr': body.ocr ? 'naps2' : 'none',
      ...corsHeaders(origin),
    });
    res.end(pdf);
    console.log(`[${new Date().toISOString()}] Built PDF from ${files.length} reviewed page(s)${body.ocr ? ', OCR' : ''}`);
    return undefined;
  } catch (err) {
    console.error(`[${new Date().toISOString()}] PDF build failed: ${err.message}`);
    return sendJson(res, 500, { ok: false, message: err.message }, origin);
  } finally {
    busy = false;
    await fsp.rm(dir, { recursive: true, force: true }).catch(() => {});
  }
}

async function handleDevices(url, res, origin) {
  const driver = url.searchParams.get('driver') || 'wia';
  if (!DRIVERS.includes(driver)) return sendJson(res, 400, { ok: false, message: `Driver must be one of: ${DRIVERS.join(', ')}` }, origin);
  if (busy) return sendJson(res, 409, { ok: false, message: 'A scan is running — try again when it finishes.' }, origin);
  try {
    const output = await runNaps2(['--listdevices', '--driver', driver], LIST_TIMEOUT_MS, { partialOnTimeout: true });
    const devices = output.split(/\r?\n/).map((l) => l.trim()).filter(Boolean);
    return sendJson(res, 200, { ok: true, driver, devices }, origin);
  } catch (err) {
    return sendJson(res, 500, { ok: false, message: err.message }, origin);
  }
}

function createServer() {
  return http.createServer((req, res) => {
    const origin = req.headers.origin;
    if (!originAllowed(origin)) {
      res.writeHead(403, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ ok: false, message: `This scanner is not shared with ${origin}. Add it to ALLOWED_ORIGINS in the scan bridge's .env.` }));
      return;
    }
    if (req.method === 'OPTIONS') {
      res.writeHead(204, corsHeaders(origin));
      res.end();
      return;
    }

    const url = new URL(req.url, 'http://127.0.0.1');
    if (req.method === 'GET' && url.pathname === '/status') {
      const exe = naps2Path();
      sendJson(res, 200, { ok: true, bridgeVersion: VERSION, naps2Installed: Boolean(exe), naps2Path: exe, busy }, origin);
    } else if (req.method === 'GET' && url.pathname === '/devices') {
      handleDevices(url, res, origin);
    } else if (req.method === 'POST' && url.pathname === '/scan') {
      handleScan(req, res, origin);
    } else if (req.method === 'POST' && url.pathname === '/pdf') {
      handlePdf(req, res, origin);
    } else {
      sendJson(res, 404, { ok: false, message: 'Not found' }, origin);
    }
  });
}

async function loadDotEnv(file) {
  try {
    const text = await fsp.readFile(file, 'utf8');
    for (const line of text.split(/\r?\n/)) {
      const trimmed = line.trim();
      if (!trimmed || trimmed.startsWith('#')) continue;
      const eq = trimmed.indexOf('=');
      if (eq === -1) continue;
      const key = trimmed.slice(0, eq).trim();
      const value = trimmed.slice(eq + 1).trim().replace(/^"(.*)"$/, '$1');
      if (!(key in process.env)) process.env[key] = value;
    }
  } catch {
    // No .env file — fine, rely on real environment variables instead.
  }
}

async function main() {
  await loadDotEnv(path.join(__dirname, '.env'));
  const port = Number(process.env.BRIDGE_PORT) || 7820;
  const server = createServer();
  server.listen(port, '127.0.0.1', () => {
    const exe = naps2Path();
    console.log(`[${new Date().toISOString()}] EDMS scan bridge ${VERSION} listening on http://127.0.0.1:${port}`);
    console.log(`  NAPS2: ${exe || 'NOT FOUND — install from https://www.naps2.com or set NAPS2_PATH'}`);
    console.log(`  Allowed EDMS addresses: ${allowedOrigins().join(', ') || '(localhost only — set ALLOWED_ORIGINS)'}`);
  });
  server.on('error', (err) => {
    console.error(err.code === 'EADDRINUSE' ? `Port ${port} is in use — is the scan bridge already running?` : err.message);
    process.exit(1);
  });
}

if (require.main === module) main();

module.exports = { createServer, scanArgs, originAllowed };
