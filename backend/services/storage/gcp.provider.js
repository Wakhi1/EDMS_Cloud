/**
 * services/storage/gcp.provider.js
 * Google Cloud Storage adapter.
 */
const { Storage } = require('@google-cloud/storage');

let storage = null;
function getStorage() {
  if (storage) return storage;
  storage = new Storage({
    projectId: process.env.GCP_PROJECT_ID,
    keyFilename: process.env.GCP_KEY_FILE_PATH,
  });
  return storage;
}

const bucket = () => getStorage().bucket(process.env.GCP_STORAGE_BUCKET);

async function upload(objectKey, buffer, contentType) {
  const file = bucket().file(objectKey);
  await file.save(buffer, { contentType, resumable: false });
  return { provider: 'gcp_storage', bucket: process.env.GCP_STORAGE_BUCKET, objectKey, region: null };
}

async function download(objectKey) {
  const [contents] = await bucket().file(objectKey).download();
  return contents;
}

async function remove(objectKey) {
  await bucket().file(objectKey).delete({ ignoreNotFound: true });
}

async function presignedGetUrl(objectKey, expiresInSeconds = 300) {
  const [url] = await bucket().file(objectKey).getSignedUrl({
    action: 'read',
    expires: Date.now() + expiresInSeconds * 1000,
  });
  return url;
}

async function testConnection() {
  try {
    const [exists] = await bucket().exists();
    if (!exists) return { ok: false, message: `Bucket "${process.env.GCP_STORAGE_BUCKET}" does not exist` };
    return { ok: true, message: `Bucket "${process.env.GCP_STORAGE_BUCKET}" reachable` };
  } catch (err) {
    return { ok: false, message: err.message };
  }
}

/** Lists "folders" (common prefixes) and files directly under `prefix`. */
async function list(prefix) {
  const normalizedPrefix = prefix && !prefix.endsWith('/') ? `${prefix}/` : (prefix || '');
  const [files, , apiResponse] = await bucket().getFiles({ prefix: normalizedPrefix, delimiter: '/', autoPaginate: false });
  const folders = (apiResponse.prefixes || []).map((p) => p.slice(normalizedPrefix.length).replace(/\/$/, ''));
  const fileNames = files.map((f) => f.name.slice(normalizedPrefix.length)).filter((name) => name && name !== '');
  return { folders, files: fileNames };
}

async function createFolder(prefix) {
  const key = prefix.endsWith('/') ? prefix : `${prefix}/`;
  await bucket().file(key).save('');
}

module.exports = { upload, download, remove, presignedGetUrl, testConnection, list, createFolder };
