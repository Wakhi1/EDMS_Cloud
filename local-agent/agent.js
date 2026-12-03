#!/usr/bin/env node
/**
 * local-agent/agent.js
 * Watches a folder on THIS machine and uploads any files dropped into it
 * to a deployed PSPF EDMS instance, via POST /api/agent/upload — the piece
 * that makes "watched folder" intake work again now that the backend is
 * deployed somewhere else and can no longer see a folder on your PC the
 * way services/intake/watchedFolder.intake.js does for a folder on the
 * server itself.
 *
 * Runs continuously: checks the folder every POLL_SECONDS (and straight
 * away when Windows reports a change in it), uploads whatever new files it
 * finds, and keeps going until stopped (Ctrl+C or closing the window). Start
 * it with start.bat (see README.md). `node agent.js --once` does a single
 * pass and exits, for use from Task Scheduler (run.ps1).
 *
 * Requires Node.js 18 or later (uses the built-in fetch/FormData/Blob —
 * no npm install needed).
 *
 * Configure via a `.env` file next to this script (copy .env.example) or
 * environment variables:
 *   API_BASE_URL   e.g. https://edms.example.gov
 *   API_KEY        generated in the deployed app: Integrations ->
 *                  "Local watched-folder agent" -> Generate key
 *   WATCH_FOLDER   absolute path to the folder to watch, e.g. C:\Scans
 *   FOLDER_ID      (optional) overrides the destination folder. Normally
 *                  leave blank: the destination is chosen in the app, on
 *                  this agent's key (Integrations -> Local agent keys)
 *   POLL_SECONDS   (optional) how often to check the folder; default 10
 */
const fsSync = require('fs');
const fs = require('fs/promises');
const path = require('path');

// Content type per extension, sent with each file so the server can OCR and
// preview it (a bare Blob arrives as application/octet-stream). The server
// also infers this itself, so an unknown extension is still safe.
const MIME_TYPES = {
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

/** A file changed this recently may still be being written (a scanner saving a multi-page PDF) — wait for the next pass. */
const SETTLE_MS = 5000;
/** Files per upload request — well under the server's limit of 50. */
const BATCH_SIZE = 20;
/** After a setup problem (bad key, no destination) wait this long before trying again, rather than every poll. */
const SETUP_RETRY_MS = 60 * 1000;
/** Partial/temporary files that scanners and Office leave behind while saving. */
const TEMP_FILE = /^~\$|^\.|\.(tmp|part|crdownload|partial)$/i;

function log(message) {
  console.log(`[${new Date().toLocaleString()}] ${message}`);
}
function logError(message) {
  console.error(`[${new Date().toLocaleString()}] ${message}`);
}

function mimeTypeFor(fileName) {
  const ext = path.extname(fileName).slice(1).toLowerCase();
  return MIME_TYPES[ext] || 'application/octet-stream';
}

function readConfig() {
  const pollSeconds = Number(process.env.POLL_SECONDS);
  return {
    apiBaseUrl: (process.env.API_BASE_URL || '').replace(/\/$/, ''),
    apiKey: process.env.API_KEY,
    watchFolder: process.env.WATCH_FOLDER,
    folderId: process.env.FOLDER_ID,
    pollMs: (Number.isFinite(pollSeconds) && pollSeconds >= 2 ? pollSeconds : 10) * 1000,
  };
}

/** Files in the watch folder that are ready to upload (not temp files, not still being written). */
async function readyFiles(watchFolder) {
  const entries = await fs.readdir(watchFolder, { withFileTypes: true });
  const now = Date.now();
  const ready = [];
  for (const entry of entries) {
    if (!entry.isFile() || TEMP_FILE.test(entry.name)) continue; // eslint-disable-line no-continue
    // eslint-disable-next-line no-await-in-loop
    const stat = await fs.stat(path.join(watchFolder, entry.name)).catch(() => null);
    if (stat && now - stat.mtimeMs >= SETTLE_MS) ready.push(entry.name);
  }
  return ready;
}

/**
 * Uploads one batch of files. Returns 'ok', 'failed' (files moved to
 * failed/) or 'setup' (a setup problem — files left where they are).
 */
async function uploadBatch(config, names) {
  const { apiBaseUrl, apiKey, watchFolder, folderId } = config;
  const form = new FormData();
  if (folderId) form.append('folderId', folderId);
  const sent = [];
  for (const name of names) {
    try {
      // eslint-disable-next-line no-await-in-loop
      const buffer = await fs.readFile(path.join(watchFolder, name));
      form.append('files', new Blob([buffer], { type: mimeTypeFor(name) }), name);
      sent.push(name);
    } catch (err) {
      // Locked by another program or removed since the folder was read — try it next pass.
      logError(`Skipped ${name} for now: ${err.code || err.message}`);
    }
  }
  if (sent.length === 0) return 'ok';

  try {
    const response = await fetch(`${apiBaseUrl}/api/agent/upload`, {
      method: 'POST',
      headers: { 'X-Api-Key': apiKey },
      body: form,
    });
    const body = await response.json().catch(() => null);
    if (response.status === 401 || response.status === 422) {
      // A setup problem (bad/revoked key, no destination folder chosen), not
      // a problem with these files — leave them where they are so they go up
      // once it's fixed.
      logError(`Not uploaded, files left in place: ${(body && body.message) || `HTTP ${response.status}`}`);
      return 'setup';
    }
    if (!response.ok) throw new Error((body && body.message) || `HTTP ${response.status}`);

    // The server reports per-file success/failure in the batch's items;
    // without inspecting those here, treat a 2xx as "delivered" and move
    // everything to processed/ — same non-durable tradeoff the server-side
    // watched-folder intake makes, documented there.
    for (const name of sent) {
      // eslint-disable-next-line no-await-in-loop
      await fs.rename(path.join(watchFolder, name), path.join(watchFolder, 'processed', name)).catch((err) => logError(`Uploaded ${name} but could not move it to processed/: ${err.message}`));
    }
    log(`Uploaded batch ${body && body.data ? body.data.batchNo : ''}: ${sent.join(', ')}`);
    return 'ok';
  } catch (err) {
    logError(`Upload failed, moved to failed/: ${err.message} (${sent.join(', ')})`);
    for (const name of sent) {
      // eslint-disable-next-line no-await-in-loop
      await fs.rename(path.join(watchFolder, name), path.join(watchFolder, 'failed', name)).catch(() => {});
    }
    return 'failed';
  }
}

/** One check of the folder: uploads everything ready, in batches. */
async function runPass(config, { quiet }) {
  const names = await readyFiles(config.watchFolder);
  if (names.length === 0) {
    if (!quiet) log(`No new files in ${config.watchFolder}.`);
    return 'ok';
  }
  log(`Found ${names.length} file(s). Uploading...`);
  let outcome = 'ok';
  for (let i = 0; i < names.length; i += BATCH_SIZE) {
    // eslint-disable-next-line no-await-in-loop
    const result = await uploadBatch(config, names.slice(i, i + BATCH_SIZE));
    if (result === 'setup') return 'setup'; // the rest would be refused too
    if (result === 'failed') outcome = 'failed';
  }
  return outcome;
}

async function main() {
  await loadDotEnv(path.join(__dirname, '.env'));
  const config = readConfig();
  const once = process.argv.includes('--once');

  if (!config.apiBaseUrl || !config.apiKey || !config.watchFolder) {
    logError('Missing required config. Set API_BASE_URL, API_KEY, and WATCH_FOLDER in .env (see .env.example).');
    process.exitCode = 1;
    return;
  }
  await fs.mkdir(path.join(config.watchFolder, 'processed'), { recursive: true });
  await fs.mkdir(path.join(config.watchFolder, 'failed'), { recursive: true });

  if (once) {
    const result = await runPass(config, { quiet: false });
    if (result !== 'ok') process.exitCode = 1;
    return;
  }

  log(`Watching ${config.watchFolder} (checking every ${config.pollMs / 1000}s). Press Ctrl+C or close this window to stop.`);

  // Check on a timer, and also soon after Windows reports a change in the
  // folder so a dropped file goes up within seconds. The timer is the
  // safety net: change events aren't reliable on network shares.
  let wake = null;
  const nudge = () => { if (wake) wake(); };
  try {
    fsSync.watch(config.watchFolder, { persistent: false }, (event, name) => {
      if (name && !TEMP_FILE.test(name)) setTimeout(nudge, SETTLE_MS + 500);
    });
  } catch {
    // Watching not supported here (e.g. some network drives) — polling alone still works.
  }

  let stopping = false;
  const stop = () => {
    if (stopping) process.exit(0);
    stopping = true;
    log('Stopping agent...');
    nudge();
  };
  process.on('SIGINT', stop);
  process.on('SIGTERM', stop);

  while (!stopping) {
    let result;
    try {
      // eslint-disable-next-line no-await-in-loop
      result = await runPass(config, { quiet: true });
    } catch (err) {
      // e.g. the watch folder is on a drive that's temporarily unavailable — keep going.
      logError(`Could not check ${config.watchFolder}: ${err.message}`);
      result = 'failed';
    }
    if (stopping) break;
    const delay = result === 'setup' ? SETUP_RETRY_MS : config.pollMs;
    // eslint-disable-next-line no-await-in-loop
    await new Promise((resolve) => {
      const timer = setTimeout(resolve, delay);
      wake = () => { clearTimeout(timer); wake = null; resolve(); };
    });
    wake = null;
  }
  log('Agent stopped.');
  process.exit(0);
}

async function loadDotEnv(file) {
  try {
    const text = await fs.readFile(file, 'utf8');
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

main().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
