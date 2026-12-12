/**
 * scripts/migrate-client-types.js
 * Applies database/patches/2026-12-12_client_types_identifiers.sql (client
 * types, client identifiers for fraud checks). Idempotent — safe to run more than once.
 *
 *   node scripts/migrate-client-types.js
 */
require('dotenv').config();
const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');

(async () => {
  const sql = fs.readFileSync(path.join(__dirname, '..', '..', 'database', 'patches', '2026-12-12_client_types_identifiers.sql'), 'utf8');
  const conn = await mysql.createConnection({
    host: process.env.DB_HOST, port: process.env.DB_PORT, user: process.env.DB_USER,
    password: process.env.DB_PASSWORD, database: process.env.DB_NAME, multipleStatements: true,
  });
  try {
    await conn.query(sql);
    console.log('Patch applied: client types, client identifiers, checklist_auto_rename setting.');
  } finally {
    await conn.end();
  }
})().catch((err) => {
  console.error('Migration failed:', err.message);
  process.exit(1);
});
