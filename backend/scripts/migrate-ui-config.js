/**
 * scripts/migrate-ui-config.js
 * One-off, idempotent migration: adds user_preferences.ui_config (granular
 * per-user appearance settings, JSON text). Safe to re-run. The API also
 * adds the column lazily on first use, so running this is optional.
 *   node scripts/migrate-ui-config.js
 */
require('dotenv').config();
const { pool } = require('../config/db');
const logger = require('../config/logger');

async function run() {
  const [[row]] = await pool.query(
    `SELECT COUNT(*) AS n FROM information_schema.COLUMNS
      WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'user_preferences' AND COLUMN_NAME = 'ui_config'`
  );
  if (row.n === 0) {
    await pool.query('ALTER TABLE user_preferences ADD COLUMN ui_config MEDIUMTEXT NULL');
    logger.info('Added user_preferences.ui_config');
  }
  logger.info('migrate-ui-config: done');
  process.exit(0);
}

run().catch((err) => {
  logger.error('migrate-ui-config failed', { error: err.message });
  process.exit(1);
});
