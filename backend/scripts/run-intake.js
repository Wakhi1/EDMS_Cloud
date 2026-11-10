/**
 * scripts/run-intake.js
 * Checks every enabled intake connector (Watched Folder, FTP, Email Intake)
 * once, files what it finds, and exits. For a cron job.
 *
 * Why: on shared hosting (Namecheap/cPanel "Setup Node.js App", which runs
 * under Phusion Passenger) the Node process is stopped when the site has
 * no traffic and only started again by the next web request — so the
 * in-process poll timers (services/capture/scheduler.js) silently stop
 * overnight. A cPanel cron job running this every few minutes keeps intake
 * going regardless. Safe alongside the running app: each connector is
 * polled under a database lock, so the two never capture a file twice.
 *
 * cPanel → Cron Jobs → every 5 minutes:
 *   cd /home/<user>/edms-api && /home/<user>/nodevenv/edms-api/<version>/bin/node scripts/run-intake.js >> logs/intake-cron.log 2>&1
 */
require('dotenv').config();
const { pool } = require('../config/db');
const logger = require('../config/logger');
const { pollAllEnabled } = require('../services/capture/scheduler');

async function run() {
  const results = await pollAllEnabled();
  const names = Object.keys(results);
  if (!names.length) {
    logger.info('run-intake: no enabled intake connectors');
  }
  for (const [id, r] of Object.entries(results)) {
    logger[r.ok ? 'info' : 'warn'](`run-intake: ${id} — ${r.message}`, { files: r.files, batchNo: r.batchNo });
  }
  await pool.end();
  process.exit(names.some((n) => !results[n].ok) ? 1 : 0);
}

run().catch(async (err) => {
  logger.error('run-intake failed', { error: err.message });
  await pool.end().catch(() => {});
  process.exit(1);
});
