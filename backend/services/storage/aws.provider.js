/**
 * services/storage/aws.provider.js
 * AWS S3 adapter. Objects are already encrypted client-side (envelope
 * encryption) before they reach this module; SSE (AES256) is also
 * enabled server-side as defence in depth.
 */
const {
  S3Client, PutObjectCommand, GetObjectCommand, DeleteObjectCommand, HeadBucketCommand, ListObjectsV2Command,
} = require('@aws-sdk/client-s3');
const { getSignedUrl } = require('@aws-sdk/s3-request-presigner');

const client = new S3Client({
  region: process.env.AWS_REGION,
  credentials: process.env.AWS_ACCESS_KEY_ID
    ? { accessKeyId: process.env.AWS_ACCESS_KEY_ID, secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY }
    : undefined, // falls back to the default credential chain / IAM role
});

const bucket = () => process.env.AWS_S3_BUCKET;

async function upload(objectKey, buffer, contentType) {
  await client.send(new PutObjectCommand({
    Bucket: bucket(),
    Key: objectKey,
    Body: buffer,
    ContentType: contentType,
    ServerSideEncryption: 'AES256',
  }));
  return { provider: 'aws_s3', bucket: bucket(), objectKey, region: process.env.AWS_REGION };
}

async function download(objectKey) {
  const res = await client.send(new GetObjectCommand({ Bucket: bucket(), Key: objectKey }));
  const chunks = [];
  for await (const chunk of res.Body) chunks.push(chunk);
  return Buffer.concat(chunks);
}

async function remove(objectKey) {
  await client.send(new DeleteObjectCommand({ Bucket: bucket(), Key: objectKey }));
}

async function presignedGetUrl(objectKey, expiresInSeconds = 300) {
  const command = new GetObjectCommand({ Bucket: bucket(), Key: objectKey });
  return getSignedUrl(client, command, { expiresIn: expiresInSeconds });
}

async function testConnection() {
  try {
    await client.send(new HeadBucketCommand({ Bucket: bucket() }));
    return { ok: true, message: `Bucket "${bucket()}" reachable in ${process.env.AWS_REGION}` };
  } catch (err) {
    return { ok: false, message: err.message };
  }
}

/** Lists "folders" (common prefixes) and files directly under `prefix`. */
async function list(prefix) {
  const normalizedPrefix = prefix && !prefix.endsWith('/') ? `${prefix}/` : (prefix || '');
  const res = await client.send(new ListObjectsV2Command({ Bucket: bucket(), Prefix: normalizedPrefix, Delimiter: '/' }));
  const folders = (res.CommonPrefixes || []).map((p) => p.Prefix.slice(normalizedPrefix.length).replace(/\/$/, ''));
  const files = (res.Contents || [])
    .map((c) => c.Key.slice(normalizedPrefix.length))
    .filter((name) => name && name !== '');
  return { folders, files };
}

async function createFolder(prefix) {
  const key = prefix.endsWith('/') ? prefix : `${prefix}/`;
  await client.send(new PutObjectCommand({ Bucket: bucket(), Key: key, Body: '' }));
}

module.exports = { upload, download, remove, presignedGetUrl, testConnection, list, createFolder };
