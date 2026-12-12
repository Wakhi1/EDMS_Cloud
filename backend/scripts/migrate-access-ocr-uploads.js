/**
 * scripts/migrate-access-ocr-uploads.js
 * Applies database/patches/2026-12-12_access_ocr_uploads.sql (department
 * grants, background OCR jobs, resumable uploads). Idempotent — safe to run more than once.
 *
 *   node scripts/migrate-access-ocr-uploads.js
 */
require('dotenv').config();
const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');

(async () => {
  const sql = fs.readFileSync(path.join(__dirname, '..', '..', 'database', 'patches', '2026-12-12_access_ocr_uploads.sql'), 'utf8');
  const conn = await mysql.createConnection({
    host: process.env.DB_HOST, port: process.env.DB_PORT, user: process.env.DB_USER,
    password: process.env.DB_PASSWORD, database: process.env.DB_NAME, multipleStatements: true,
  });
  try {
    await conn.query(sql);
    console.log('Patch applied: department grants, OCR jobs, upload sessions, settings.');
  } finally {
    await conn.end();
  }
})().catch((err) => {
  console.error('Migration failed:', err.message);
  process.exit(1);
});
