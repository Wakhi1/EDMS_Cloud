/**
 * routes/license.routes.js
 * This deployment's license — see services/license.service.js.
 *
 *   GET  /api/license/status    public: the local verdict (no network wait)
 *   POST /api/license/install   { content } — a .lic / .json / .txt license file
 *   POST /api/license/activate  { licenseKey } — fetch and install the file for a key
 *   POST /api/license/check     check in with Docsecure now
 *
 * While the deployment is locked (no license, lapsed, revoked …) install,
 * activate and check are open without signing in — otherwise nobody could
 * get back in. A license installed that way must be for the same company
 * as the one it replaces. While the license is usable they need a System
 * Administrator of the home company.
 */
const express = require('express');
const { body, validationResult } = require('express-validator');

const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { isHomeCompanyAdmin } = require('../middleware/rbac.middleware');
const { logAudit } = require('../services/audit.service');
const license = require('../services/license.service');

const router = express.Router();

const ERROR_MESSAGES = {
  not_configured: 'This deployment is not configured to reach Docsecure’s licensing platform.',
  provider_unreachable: 'Could not reach Docsecure’s licensing platform. Check the internet connection, or install a license file instead.',
  not_found: 'That license key was not recognized.',
  expired: 'That license has expired.',
  suspended: 'That license is suspended. Contact Docsecure.',
  revoked: 'That license has been revoked.',
  company_suspended: 'This organization’s account is suspended. Contact Docsecure.',
  superseded: 'That license has been replaced by a newer one. Install the newer license.',
  other_company: 'That license is for a different organization. Sign in as a System Administrator to change organization.',
};

function payload(s) {
  return {
    active: !!s.allowAccess, // older clients read this
    status: s.status,
    allowAccess: !!s.allowAccess,
    reason: s.allowAccess ? undefined : s.reason || s.status,
    message: s.message,
    warning: s.warning || null,
    companyCode: s.companyCode,
    companyName: s.companyName,
    licenseType: s.licenseType,
    licenseKey: s.licenseKey ? `${String(s.licenseKey).slice(0, 8)}…` : undefined,
    expiresAt: s.expiresAt,
    countdown: s.expiresAt ? license.formatCountdown(s.expiresAt) : undefined,
    maxUsers: s.maxUsers,
    enabledModules: s.enabledModules,
    checkInHours: s.checkInHours,
    graceDays: s.graceDays,
    lastOnlineCheckAt: s.lastOnlineCheckAt,
    lastCheckAttemptAt: s.lastCheckAttemptAt,
    lastCheckError: s.lastCheckError,
    checkDueAt: s.checkDueAt,
    graceEndsAt: s.graceEndsAt,
    legacy: !!s.legacy,
  };
}

/**
 * Open while locked; home-company System Administrator while usable.
 * Sets req.licenseGuard = { locked, previous } for the handlers.
 */
async function adminUnlessLocked(req, res, next) {
  try {
    const status = await license.checkDeploymentLicense('status_check');
    req.licenseGuard = { locked: !status.ok, previous: status };
    if (!status.ok) return next();
    return authenticate(req, res, () => {
      if (!isHomeCompanyAdmin(req.user)) return fail(res, 'Only a System Administrator can change the license while it is active.', 403);
      return next();
    });
  } catch (err) {
    return next(err);
  }
}

/** Signed-out changes must stay with the company already licensed here. */
function expectedCompany(req) {
  return req.user ? null : req.licenseGuard?.previous?.companyCode || null;
}

/** GET /api/license/status */
router.get(
  '/status',
  asyncHandler(async (req, res) => {
    const result = await license.checkDeploymentLicense('status_check');
    return ok(res, payload(result));
  })
);

/** POST /api/license/install — { content } (the file's text) */
router.post(
  '/install',
  adminUnlessLocked,
  [body('content').isString().isLength({ min: 20, max: 64 * 1024 }).withMessage('Choose a license file (.lic, .json or .txt).')],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, errors.array()[0].msg, 422, errors.array());

    let status;
    try {
      status = await license.installLicense(req.body.content, { expectCompanyCode: expectedCompany(req) });
    } catch (err) {
      if (err instanceof license.LicenseFileError) {
        await logAudit({ userId: req.user?.id, companyId: req.user?.companyId, action: 'License install rejected', recordType: 'license', recordId: err.code, detail: err.message, ip: req.ip });
        return fail(res, err.message, err.code === 'other_company' ? 403 : 400, { code: err.code });
      }
      throw err;
    }
    await logAudit({ userId: req.user?.id, companyId: req.user?.companyId, action: 'License installed', recordType: 'license', recordId: String(status.licenseKey || '').slice(0, 8), detail: `${status.companyCode} · ${status.licenseType} · expires ${String(status.expiresAt).slice(0, 10)}`, ip: req.ip });
    return ok(res, payload(status), 'License installed');
  })
);

/** POST /api/license/activate — { licenseKey } */
router.post(
  '/activate',
  adminUnlessLocked,
  [body('licenseKey').trim().notEmpty().withMessage('License key is required')],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());

    const result = await license.activateLicense(req.body.licenseKey, { expectCompanyCode: expectedCompany(req) });
    if (!result.activated) {
      return fail(res, ERROR_MESSAGES[result.reason] || `License key invalid: ${result.reason}`, result.reason === 'other_company' ? 403 : 400, { reason: result.reason });
    }
    await logAudit({ userId: req.user?.id, companyId: req.user?.companyId, action: 'License activated', recordType: 'license', recordId: String(req.body.licenseKey).slice(0, 8), ip: req.ip });
    return ok(res, payload(result.status), 'License activated');
  })
);

/** POST /api/license/check — check in with Docsecure now. */
router.post(
  '/check',
  adminUnlessLocked,
  asyncHandler(async (req, res) => {
    const status = await license.checkIn('manual');
    return ok(res, payload(status), status.allowAccess ? 'License confirmed' : 'License checked');
  })
);

module.exports = router;
