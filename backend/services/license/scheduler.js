/**
 * services/license/scheduler.js
 * Start-up and periodic license handling.
 *
 *  - runInitialCheck (awaited by server.js before it listens): re-verifies
 *    the stored license's signature and evaluates it locally. Quick, and
 *    never waits on the network — if a check-in is due it runs in the
 *    background.
 *  - startScheduler: every 15 minutes, evaluates the license again; the
 *    service checks in online only when the license's own check-in window
 *    (checkInHours) is nearly up, or while in grace / locked.
 */
const logger = require('../../config/logger');
const license = require('../license.service');

const TICK_MS = 15 * 60 * 1000;

let timer = null;

async function runInitialCheck() {
  try {
    const result = await license.checkDeploymentLicense('startup');
    logger.info('License verified at start-up', {
      status: result.status,
      companyCode: result.companyCode,
      expiresAt: result.expiresAt,
      checkDueAt: result.checkDueAt,
    });
  } catch (err) {
    logger.error('License start-up check failed', { error: err.message });
  }
}

function startScheduler() {
  if (timer) return;
  timer = setInterval(() => {
    license
      .getStatus()
      .then((s) => {
        if (s.status !== 'active') logger.warn('License status', { status: s.status, message: s.warning || s.message });
      })
      .catch((err) => logger.error('License scheduler tick failed', { error: err.message }));
  }, TICK_MS);
  timer.unref?.();
  logger.info('License scheduler started', { tickMs: TICK_MS });
}

module.exports = { runInitialCheck, startScheduler };
