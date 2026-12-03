/**
 * services/intake/watchedFolder.intake.js
 * Auto-captures files dropped into a local directory — zero external
 * credentials needed, so this is the one intake channel fully demoable
 * without real infrastructure. Also the landing point for a physical
 * network scanner's "scan to folder" feature: point the scanner at this
 * same directory and it's picked up on the next poll, same as any other
 * file.
 *
 * "Don't reprocess" strategy: a captured file is moved into a `processed/`
 * (or `failed/`) subdirectory as part of poll() itself, before the caller
 * even attempts registration — see services/capture/batch.service.js for
 * why this simpler-but-non-durable tradeoff is acceptable here.
 */
const fs = require('fs/promises');
const path = require('path');
const { mimeFromExtension } = require('../../utils/mimeType');
const logger = require('../../config/logger');

// The relative-path fallback ('./watched-intake') must anchor somewhere
// that doesn't depend on the process's current working directory — a
// service manager (pm2/systemd/IIS) can launch `node server.js` from a
// different cwd than `backend/`, which silently pointed this at the wrong
// (or a non-writable) directory in production. __dirname is stable
// regardless of launch cwd; an absolute WATCHED_INTAKE_ROOT still wins
// either way.
function root() {
  const configured = process.env.WATCHED_INTAKE_ROOT;
  if (configured) return path.resolve(configured);
  // The API's own folder (backend/ = edms_api/ on the server), whose .htaccess
  // denies web access — never the public site folder above it.
  return path.resolve(__dirname, '../../watched-intake');
}

/** Resolves config.path under the intake root, rejecting any attempt to escape it. */
function inboxDir(config) {
  const base = root();
  const resolved = path.resolve(base, config.path || '');
  if (resolved !== base && !resolved.startsWith(base + path.sep)) {
    throw new Error('Invalid watched-folder path');
  }
  return resolved;
}

async function ensureDirs(config) {
  const dir = inboxDir(config);
  await fs.mkdir(dir, { recursive: true });
  await fs.mkdir(path.join(dir, 'processed'), { recursive: true });
  await fs.mkdir(path.join(dir, 'failed'), { recursive: true });
  return dir;
}

async function testConnection(config) {
  try {
    const dir = await ensureDirs(config || {});
    if (!config?.defaultFolderId && !process.env.CAPTURE_DEFAULT_FOLDER_ID) {
      return { ok: false, message: `Watching ${dir}, but no destination folder is chosen — files will wait there until one is set` };
    }
    return { ok: true, message: `Watching ${dir}` };
  } catch (err) {
    return { ok: false, message: err.message };
  }
}

/**
 * Reads every file directly under the inbox dir (subdirectories like
 * processed/failed are naturally excluded since readdir + isFile() only
 * returns direct file entries), moves each into processed/ immediately,
 * and returns their bytes. A file that later fails registration still
 * shows up as a failed capture_batch_item — just not auto-retried.
 *
 * Each file is handled independently: one file that's still being written
 * by an OS-level copy (read fails) or can't be renamed (locked by another
 * process) is logged and left in place for the next poll, rather than
 * aborting every other file already queued in this same directory listing.
 */
async function poll(config) {
  const dir = await ensureDirs(config);
  const entries = await fs.readdir(dir, { withFileTypes: true });
  const files = [];
  for (const entry of entries) {
    // Hidden files (".keep", ".DS_Store", an FTP client's ".part" upload) are never records.
    if (!entry.isFile() || entry.name.startsWith('.')) continue;
    const filePath = path.join(dir, entry.name);
    try {
      const buffer = await fs.readFile(filePath);
      // Never overwrite an earlier file of the same name in processed/.
      // eslint-disable-next-line no-await-in-loop
      const storedName = await freeName(path.join(dir, 'processed'), entry.name);
      await fs.rename(filePath, path.join(dir, 'processed', storedName));
      files.push({ fileName: entry.name, storedName, buffer, mimeType: mimeFromExtension(entry.name) });
    } catch (err) {
      logger.warn('Watched-folder intake: failed to read/move one file, skipping it this poll', { fileName: entry.name, error: err.message });
    }
  }
  return files;
}

/** [name], or "name (n).ext" if [dir] already has a file called [name]. */
async function freeName(dir, name) {
  const ext = path.extname(name);
  const stem = name.slice(0, name.length - ext.length);
  let candidate = name;
  for (let i = 1; i < 1000; i += 1) {
    // eslint-disable-next-line no-await-in-loop
    const exists = await fs.access(path.join(dir, candidate)).then(() => true, () => false);
    if (!exists) return candidate;
    candidate = `${stem} (${i})${ext}`;
  }
  return `${stem}-${Date.now()}${ext}`;
}

/** After capture, moves the files that failed from processed/ to failed/ so they're easy to find and retry. */
async function markFailed(config, storedNames) {
  if (!storedNames.length) return;
  const dir = await ensureDirs(config);
  for (const name of storedNames) {
    try {
      // eslint-disable-next-line no-await-in-loop
      const target = await freeName(path.join(dir, 'failed'), name);
      // eslint-disable-next-line no-await-in-loop
      await fs.rename(path.join(dir, 'processed', name), path.join(dir, 'failed', target));
    } catch (err) {
      logger.warn('Watched-folder intake: could not move a failed file to failed/', { fileName: name, error: err.message });
    }
  }
}

// ---------------------------------------------------------------------------
// File operations for the Capture & Scan screen. Every name is reduced to a
// plain file name (no directories, no hidden files), so nothing outside the
// configured intake folder can be read, written or deleted.
// ---------------------------------------------------------------------------

const AREAS = ['inbox', 'processed', 'failed'];

function safeName(name) {
  const base = path.basename(String(name || ''));
  if (!base || base !== String(name) || base.startsWith('.') || base.includes('\0')) throw new Error('Invalid file name');
  return base;
}

function areaDir(dir, area) {
  if (!AREAS.includes(area)) throw new Error('Invalid area');
  return area === 'inbox' ? dir : path.join(dir, area);
}

/** Files waiting in the inbox plus the most recent processed/failed ones, newest first. */
async function listFiles(config, { limit = 200 } = {}) {
  const dir = await ensureDirs(config);
  const result = { root: dir };
  for (const area of AREAS) {
    const target = areaDir(dir, area);
    // eslint-disable-next-line no-await-in-loop
    const entries = await fs.readdir(target, { withFileTypes: true });
    const files = [];
    for (const entry of entries) {
      if (!entry.isFile() || entry.name.startsWith('.')) continue; // eslint-disable-line no-continue
      // eslint-disable-next-line no-await-in-loop
      const stat = await fs.stat(path.join(target, entry.name)).catch(() => null);
      if (stat) files.push({ name: entry.name, size: stat.size, modifiedAt: stat.mtime.toISOString(), mimeType: mimeFromExtension(entry.name) });
    }
    files.sort((a, b) => b.modifiedAt.localeCompare(a.modifiedAt));
    result[area] = files.slice(0, limit);
    result[`${area}Count`] = files.length;
  }
  return result;
}

/** Saves an uploaded file into the inbox; a name already waiting there gets a numeric suffix. */
async function saveToInbox(config, name, buffer) {
  const dir = await ensureDirs(config);
  const base = safeName(name);
  const ext = path.extname(base);
  const stem = base.slice(0, base.length - ext.length);
  let candidate = base;
  for (let i = 1; ; i += 1) {
    try {
      // 'wx' fails if the file exists, so two uploads never overwrite each other.
      // eslint-disable-next-line no-await-in-loop
      await fs.writeFile(path.join(dir, candidate), buffer, { flag: 'wx' });
      return candidate;
    } catch (err) {
      if (err.code !== 'EEXIST' || i > 500) throw err;
      candidate = `${stem} (${i})${ext}`;
    }
  }
}

async function readAreaFile(config, area, name) {
  const dir = await ensureDirs(config);
  const file = path.join(areaDir(dir, area), safeName(name));
  return { buffer: await fs.readFile(file), mimeType: mimeFromExtension(name) };
}

async function deleteAreaFile(config, area, name) {
  const dir = await ensureDirs(config);
  await fs.unlink(path.join(areaDir(dir, area), safeName(name)));
}

/** Moves a processed/failed file back into the inbox so the next poll captures it again. */
async function requeue(config, area, name) {
  if (area === 'inbox') throw new Error('File is already waiting in the inbox');
  const dir = await ensureDirs(config);
  const base = safeName(name);
  const target = await freeName(dir, base);
  await fs.rename(path.join(areaDir(dir, area), base), path.join(dir, target));
  return target;
}

module.exports = {
  poll, markFailed, testConnection, listFiles, saveToInbox, readAreaFile, deleteAreaFile, requeue, AREAS,
};
