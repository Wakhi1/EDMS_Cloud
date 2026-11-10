/**
 * services/storage/azure.provider.js
 * Azure Blob Storage adapter. Azure encrypts at rest by default
 * (Storage Service Encryption); we still upload pre-encrypted bytes.
 */
const { BlobServiceClient } = require('@azure/storage-blob');

let serviceClient = null;
function getServiceClient() {
  if (serviceClient) return serviceClient;
  serviceClient = BlobServiceClient.fromConnectionString(process.env.AZURE_STORAGE_CONNECTION_STRING);
  return serviceClient;
}

function getContainerClient() {
  return getServiceClient().getContainerClient(process.env.AZURE_STORAGE_CONTAINER);
}

async function upload(objectKey, buffer, contentType) {
  const containerClient = getContainerClient();
  const blockBlobClient = containerClient.getBlockBlobClient(objectKey);
  await blockBlobClient.uploadData(buffer, { blobHTTPHeaders: { blobContentType: contentType } });
  return { provider: 'azure_blob', bucket: process.env.AZURE_STORAGE_CONTAINER, objectKey, region: null };
}

async function download(objectKey) {
  const containerClient = getContainerClient();
  const blockBlobClient = containerClient.getBlockBlobClient(objectKey);
  const downloadResponse = await blockBlobClient.download();
  const chunks = [];
  for await (const chunk of downloadResponse.readableStreamBody) chunks.push(chunk);
  return Buffer.concat(chunks);
}

async function remove(objectKey) {
  await getContainerClient().getBlockBlobClient(objectKey).deleteIfExists();
}

async function presignedGetUrl(objectKey, expiresInSeconds = 300) {
  const { BlobSASPermissions, generateBlobSASQueryParameters, StorageSharedKeyCredential } = require('@azure/storage-blob');
  const match = process.env.AZURE_STORAGE_CONNECTION_STRING.match(/AccountName=([^;]+);AccountKey=([^;]+)/);
  if (!match) throw new Error('Cannot derive SAS credentials from connection string');
  const [, accountName, accountKey] = match;
  const credential = new StorageSharedKeyCredential(accountName, accountKey);
  const expiresOn = new Date(Date.now() + expiresInSeconds * 1000);
  const sas = generateBlobSASQueryParameters(
    {
      containerName: process.env.AZURE_STORAGE_CONTAINER,
      blobName: objectKey,
      permissions: BlobSASPermissions.parse('r'),
      expiresOn,
    },
    credential
  ).toString();
  return `${getContainerClient().getBlockBlobClient(objectKey).url}?${sas}`;
}

async function testConnection() {
  try {
    const exists = await getContainerClient().exists();
    if (!exists) return { ok: false, message: `Container "${process.env.AZURE_STORAGE_CONTAINER}" does not exist` };
    return { ok: true, message: `Container "${process.env.AZURE_STORAGE_CONTAINER}" reachable` };
  } catch (err) {
    return { ok: false, message: err.message };
  }
}

/** Lists virtual "folders" (blob-name prefixes) and files directly under `prefix`. */
async function list(prefix) {
  const normalizedPrefix = prefix && !prefix.endsWith('/') ? `${prefix}/` : (prefix || '');
  const folders = [];
  const files = [];
  for await (const item of getContainerClient().listBlobsByHierarchy('/', { prefix: normalizedPrefix })) {
    const name = item.name.slice(normalizedPrefix.length).replace(/\/$/, '');
    if (!name) continue;
    if (item.kind === 'prefix') folders.push(name);
    else if (!name.endsWith('.keep')) files.push(name);
  }
  return { folders, files };
}

async function createFolder(prefix) {
  const key = `${prefix.endsWith('/') ? prefix : `${prefix}/`}.keep`;
  await getContainerClient().getBlockBlobClient(key).uploadData(Buffer.from(''));
}

module.exports = { upload, download, remove, presignedGetUrl, testConnection, list, createFolder };
