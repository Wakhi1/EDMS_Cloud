/**
 * services/storage/storage.service.js
 * Provider-agnostic facade. Every route/service calls THIS module, never
 * the individual cloud SDKs directly — so switching AWS -> Azure -> GCP
 * (per ACTIVE_STORAGE_PROVIDER) never touches business logic.
 */
const aws = require('./aws.provider');
const azure = require('./azure.provider');
const gcp = require('./gcp.provider');
const local = require('./local.provider');
const logger = require('../../config/logger');
const { pool } = require('../../config/db');

/**
 * Single source of truth for the storage-type connectors — also imported by
 * integrations.routes.js's browse/create-folder endpoints, so both places
 * dispatch through the exact same provider map.
 */
const providers = { aws_s3: aws, azure_blob: azure, gcp_storage: gcp, local };

/**
 * Reads the admin-selected storage provider from system_settings (set via
 * PUT /api/integrations/storage-location) so switching it in the
 * Integrations screen takes effect immediately, with no server restart.
 * Falls back to ACTIVE_STORAGE_PROVIDER/'local' if no row exists yet.
 *
 * [providerId]: explicit override (e.g. a per-upload storage-location choice
 * made in Smart Upload) — bypasses the system_settings lookup entirely when
 * given, without changing the *global* active provider.
 */
async function activeProvider(providerId) {
  let key = providerId;
  if (!key) {
    const [[row]] = await pool.query(
      "SELECT setting_value FROM system_settings WHERE setting_key = 'active_storage_provider'"
    );
    key = row?.setting_value || process.env.ACTIVE_STORAGE_PROVIDER || 'local';
  }
  const provider = providers[key];
  if (!provider) throw new Error(`Unknown storage provider "${key}"`);
  return { key, provider };
}

/**
 * Uploads already-encrypted bytes and returns metadata to persist in
 * document_storage_objects. [providerId]: optional per-call override, see
 * activeProvider().
 */
async function uploadEncrypted(objectKey, encryptedBuffer, contentType = 'application/octet-stream', providerId) {
  const { key, provider } = await activeProvider(providerId);
  const result = await provider.upload(objectKey, encryptedBuffer, contentType);
  logger.info('Document object uploaded', { provider: key, objectKey, bytes: encryptedBuffer.length });
  return result;
}

/** Downloads raw ciphertext bytes for a given storage row. Decrypt separately via crypto.service. */
async function downloadEncrypted(storageObjectRow) {
  const provider = providers[storageObjectRow.provider];
  if (!provider) throw new Error(`Storage provider "${storageObjectRow.provider}" is not configured on this server`);
  // Local disk also gets the folder the file was written to (see local.provider.js#download).
  return provider.download(storageObjectRow.object_key, storageObjectRow.bucket_or_container);
}

async function deleteObject(storageObjectRow) {
  const provider = providers[storageObjectRow.provider];
  if (!provider) throw new Error(`Storage provider "${storageObjectRow.provider}" is not configured on this server`);
  return provider.remove(storageObjectRow.object_key);
}

async function presignedGetUrl(storageObjectRow, expiresInSeconds = 300) {
  const provider = providers[storageObjectRow.provider];
  if (!provider) throw new Error(`Storage provider "${storageObjectRow.provider}" is not configured on this server`);
  return provider.presignedGetUrl(storageObjectRow.object_key, expiresInSeconds);
}

module.exports = { providers, activeProvider, uploadEncrypted, downloadEncrypted, deleteObject, presignedGetUrl };
