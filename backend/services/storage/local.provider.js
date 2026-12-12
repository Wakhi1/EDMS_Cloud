/**
 * services/storage/local.provider.js
 * Filesystem fallback for local/XAMPP development when no cloud
 * credentials are configured yet. Same interface as the cloud providers
 * so routes never need to know which one is active.
 */
const fs = require('fs/promises');
const { constants: fsConstants } = require('fs');
const path = require('path');
const logger = require('../../config/logger');

function rootDir() {
  return path.resolve(process.env.LOCAL_STORAGE_PATH || './storage');
}

function resolvePath(objectKey) {
  return path.join(rootDir(), objectKey);
}

/** Resolves a user-supplied prefix under rootDir, rejecting any attempt to escape it (e.g. "../"). */
function resolveWithinRoot(prefix) {
  const root = rootDir();
  const resolved = path.resolve(root, prefix || '');
  if (resolved !== root && !resolved.startsWith(root + path.sep)) {
    throw new Error('Invalid folder path');
  }
  return resolved;
}

async function upload(objectKey, buffer) {
  const filePath = resolvePath(objectKey);
  await fs.mkdir(path.dirname(filePath), { recursive: true });
  await fs.writeFile(filePath, buffer);
  return { provider: 'local', bucket: rootDir(), objectKey, region: null };
}

/**
 * Reads a stored object. The storage folder can move between deployments
 * (a different LOCAL_STORAGE_PATH, app root or working directory), so when
 * the file isn't under today's root this also tries the root it was written
 * to (document_storage_objects.bucket_or_container) and the API folder's own
 * ./storage, and logs where it was found so the setting can be corrected.
 */
async function download(objectKey, recordedRoot) {
  const roots = [rootDir()];
  if (recordedRoot && path.isAbsolute(recordedRoot)) roots.push(path.resolve(recordedRoot));
  roots.push(path.resolve(__dirname, '..', '..', 'storage'));
  const tried = [];
  for (const root of [...new Set(roots)]) {
    try {
      const buffer = await fs.readFile(path.join(root, objectKey));
      if (root !== rootDir()) {
        logger.warn('Stored file found outside the current storage folder; point LOCAL_STORAGE_PATH at it', { objectKey, foundIn: root, currentRoot: rootDir() });
      }
      return buffer;
    } catch (err) {
      if (err.code !== 'ENOENT') throw err;
      tried.push(root);
    }
  }
  logger.error('Stored file missing from every storage folder', { objectKey, lookedIn: tried });
  const err = new Error('The stored file for this record is missing on the server. An administrator can find details in the API log.');
  err.code = 'ENOENT';
  err.status = 404;
  throw err;
}

async function remove(objectKey) {
  await fs.rm(resolvePath(objectKey), { force: true });
}

async function presignedGetUrl(objectKey) {
  // No real signed URL for local disk — documents are always fetched
  // through the authenticated /api/documents/:id/content route instead.
  return `/api/documents/local-object/${encodeURIComponent(objectKey)}`;
}

async function testConnection() {
  try {
    await fs.mkdir(rootDir(), { recursive: true });
    await fs.access(rootDir(), fsConstants.W_OK);
    return { ok: true, message: `Writable at ${rootDir()}` };
  } catch (err) {
    return { ok: false, message: err.message };
  }
}

/** Lists subdirectories (folders) and files directly under `prefix`. */
async function list(prefix) {
  const dir = resolveWithinRoot(prefix);
  let entries;
  try {
    entries = await fs.readdir(dir, { withFileTypes: true });
  } catch (err) {
    if (err.code === 'ENOENT') return { folders: [], files: [] };
    throw err;
  }
  return {
    folders: entries.filter((e) => e.isDirectory()).map((e) => e.name),
    files: entries.filter((e) => e.isFile()).map((e) => e.name),
  };
}

async function createFolder(prefix) {
  const dir = resolveWithinRoot(prefix);
  await fs.mkdir(dir, { recursive: true });
}

module.exports = { upload, download, remove, presignedGetUrl, testConnection, list, createFolder, rootDir };
