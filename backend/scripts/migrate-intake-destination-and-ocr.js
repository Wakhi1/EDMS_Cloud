/**
 * scripts/migrate-intake-destination-and-ocr.js
 * One-off, idempotent migration for a database created before this change:
 *   - api_keys.default_folder_id — the Repository folder a local watched-folder
 *     agent's uploads are filed into (routes/agentUpload.routes.js)
 *   - the ocr_engine / ocr_language / scan_bridge_url settings behind
 *     Settings -> OCR & scanning (services/ocr.service.js)
 * Safe to re-run.
 *
 * A fresh install doesn't need this at all — database/pspf_edms_schema.sql
 * already declares these. Run manually:
 *   node scripts/migrate-intake-destination-and-ocr.js
 */
require('dotenv').config();
const { pool } = require('../config/db');
const logger = require('../config/logger');

const SETTINGS = [
  ['ocr_engine', 'builtin', 'Default OCR engine: builtin (Tesseract on the server) or naps2 (NAPS2 OCR at scan time, and on the server when NAPS2 is installed there)'],
  ['ocr_language', 'eng', 'OCR language code(s), e.g. eng or eng+por'],
  ['scan_bridge_url', 'http://127.0.0.1:7820', 'Address of the NAPS2 scan bridge on each scanning PC (see /local-agent)'],
];

async function columnExists(table, column) {
  const [[row]] = await pool.query(
    `SELECT COUNT(*) AS n FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?`,
    [table, column]
  );
  return Number(row.n) > 0;
}

async function run() {
  if (!(await columnExists('api_keys', 'default_folder_id'))) {
    await pool.query(
      `ALTER TABLE api_keys
         ADD COLUMN default_folder_id INT UNSIGNED NULL AFTER scope,
         ADD CONSTRAINT fk_apikey_folder FOREIGN KEY (default_folder_id) REFERENCES folders(id) ON DELETE SET NULL`
    );
    logger.info('Added api_keys.default_folder_id');
  }

  const [[owner]] = await pool.query("SELECT company_id FROM system_settings WHERE setting_key = 'storage_capacity_bytes'");
  const companyId = owner ? owner.company_id : 1;
  for (const [key, value, description] of SETTINGS) {
    // eslint-disable-next-line no-await-in-loop
    const [result] = await pool.query(
      'INSERT IGNORE INTO system_settings (setting_key, company_id, setting_value, description) VALUES (?, ?, ?, ?)',
      [key, companyId, value, description]
    );
    if (result.affectedRows) logger.info(`Seeded ${key}`);
  }

  // Audit entries written before logAudit derived the company from the
  // acting user have none; the Audit Trail is now filtered by company, so
  // give them their user's. Not part of the hash chain, so it stays valid.
  const [backfill] = await pool.query(
    `UPDATE audit_log a JOIN users u ON u.id = a.user_id SET a.company_id = u.company_id WHERE a.company_id IS NULL`
  );
  if (backfill.affectedRows) logger.info(`Backfilled company on ${backfill.affectedRows} audit entries`);

  logger.info('migrate-intake-destination-and-ocr: done');
  process.exit(0);
}

run().catch((err) => {
  logger.error('migrate-intake-destination-and-ocr failed', { error: err.message });
  process.exit(1);
});
