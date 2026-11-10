/**
 * routes/settings.routes.js
 * System Settings, backed directly by `system_settings` — System
 * Administrator edits, System Administrator + Records Manager view (same
 * split as retention.routes.js's schedule editing).
 */
const express = require('express');
const { body, validationResult } = require('express-validator');

const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const {
  requireModuleAccess, allowRoles, isHomeCompany, isHomeCompanyAdmin, requireHomeCompanyAdmin,
} = require('../middleware/rbac.middleware');
const { logAudit } = require('../services/audit.service');
const { getStoredLicenseKey, verifyLicenseKeyWithProvider } = require('../services/license.service');

const { MIN_RETENTION_DAYS } = require('../services/audit/retention.scheduler');
const { getSetting } = require('../services/settings.service');
const { getOcrConfig, naps2ConsolePath, OCR_ENGINES, OCR_LANGUAGE_PATTERN } = require('../services/ocr.service');

const DEFAULT_SCAN_BRIDGE_URL = 'http://127.0.0.1:7820';

const router = express.Router();
router.use(authenticate);

/**
 * GET /api/settings — system settings are deployment-wide, so only the
 * home company sees them; any other company gets an empty list (not a
 * 403, which would bounce them off the whole Settings screen).
 */
router.get('/', requireModuleAccess('settings'), asyncHandler(async (req, res) => {
  if (!isHomeCompany(req.user)) return ok(res, []);
  const [rows] = await pool.query('SELECT * FROM system_settings ORDER BY setting_key');
  return ok(res, rows);
}));

/**
 * GET /api/settings/deployment-access — whether the caller may manage
 * deployment-wide things (system settings, integrations, backups, the
 * active watermark), so screens can hide what would be refused.
 */
router.get('/deployment-access', asyncHandler(async (req, res) => ok(res, {
  homeCompany: isHomeCompany(req.user),
  canManage: isHomeCompanyAdmin(req.user),
})));

/**
 * GET /api/settings/scanning — the OCR/scanning settings the in-app Scan
 * dialog needs (engine, language, scan bridge address). Open to every
 * signed-in user, unlike GET / above: anyone who can upload can scan, and
 * none of these values are sensitive.
 */
router.get('/scanning', asyncHandler(async (req, res) => {
  const [{ engine, language }, bridgeUrl] = await Promise.all([getOcrConfig(), getSetting('scan_bridge_url', DEFAULT_SCAN_BRIDGE_URL)]);
  return ok(res, {
    ocrEngine: engine,
    ocrLanguage: language,
    scanBridgeUrl: bridgeUrl || DEFAULT_SCAN_BRIDGE_URL,
    serverNaps2Installed: Boolean(naps2ConsolePath()),
  });
}));

/** GET /api/settings/me/preferences — per-user appearance/UX settings. Registered before PUT /:key (a wildcard route) so it isn't shadowed. */
router.get('/me/preferences', asyncHandler(async (req, res) => {
  const [[row]] = await pool.query('SELECT theme_mode, density FROM user_preferences WHERE user_id = ?', [req.user.id]);
  return ok(res, row || { theme_mode: 'system', density: 'comfortable' });
}));

/** PUT /api/settings/me/preferences — { themeMode?, density? } */
router.put(
  '/me/preferences',
  [
    body('themeMode').optional().isIn(['system', 'light', 'dark']),
    body('density').optional().isIn(['comfortable', 'compact']),
  ],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());

    const { themeMode, density } = req.body;
    await pool.query(
      `INSERT INTO user_preferences (user_id, company_id, theme_mode, density) VALUES (?, ?, COALESCE(?, 'system'), COALESCE(?, 'comfortable'))
       ON DUPLICATE KEY UPDATE
         theme_mode = COALESCE(?, theme_mode),
         density = COALESCE(?, density)`,
      [req.user.id, req.user.companyId, themeMode || null, density || null, themeMode || null, density || null]
    );
    return ok(res, null, 'Preferences updated');
  })
);

/**
 * PUT /api/settings/theme — { primaryColor?, secondaryColor?, accentColor? }
 * (each "#RRGGBB" or omitted to leave unchanged). Pushes this company's
 * brand colors up to docsecure-platform-provider — the actual owner of
 * branding — authenticated by this deployment's own stored license key,
 * not a separate credential. Registered before PUT /:key (a wildcard
 * route) so it isn't shadowed.
 */
router.put(
  '/theme',
  allowRoles('System Administrator'),
  requireHomeCompanyAdmin,
  [
    body('primaryColor').optional({ checkFalsy: true }).matches(/^#[0-9a-fA-F]{6}$/),
    body('secondaryColor').optional({ checkFalsy: true }).matches(/^#[0-9a-fA-F]{6}$/),
    body('accentColor').optional({ checkFalsy: true }).matches(/^#[0-9a-fA-F]{6}$/),
  ],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Enter colors as #RRGGBB.', 422, errors.array());

    const licenseKey = await getStoredLicenseKey();
    if (!licenseKey) return fail(res, 'This deployment has no active license to update branding for.', 409);

    const baseUrl = process.env.PLATFORM_PROVIDER_BASE_URL;
    if (!baseUrl) return fail(res, 'This deployment is not configured to reach DocSecure’s licensing platform.', 502);

    const verification = await verifyLicenseKeyWithProvider(licenseKey);
    if (!verification.valid) return fail(res, 'This deployment’s license is not currently valid.', 403);

    let payload;
    try {
      const response = await fetch(`${baseUrl}/companies/${encodeURIComponent(verification.companyCode)}/theme`, {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ licenseKey, ...req.body }),
      });
      payload = await response.json();
      if (!response.ok) return fail(res, payload.error || 'Could not update theme.', response.status);
    } catch {
      return fail(res, 'Could not reach DocSecure’s licensing platform.', 502);
    }

    await logAudit({ userId: req.user.id, companyId: req.user.companyId, action: 'Edit', recordType: 'branding_theme', recordId: 'theme', ip: req.ip });
    return ok(res, null, 'Theme updated');
  })
);

/** PUT /api/settings/:key — { value }. Registered last since it's a wildcard route. */
router.put(
  '/:key',
  allowRoles('System Administrator'),
  requireHomeCompanyAdmin,
  [body('value').exists()],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());

    const [[before]] = await pool.query('SELECT setting_value FROM system_settings WHERE setting_key = ?', [req.params.key]);
    if (!before) return fail(res, 'Unknown setting key', 404);
    if (req.params.key === 'audit_chain_anchor_hash') return fail(res, 'This value is managed automatically', 403);
    if (req.params.key === 'audit_retention_days') {
      const days = Number(req.body.value);
      if (!Number.isInteger(days) || days < 0 || (days > 0 && days < MIN_RETENTION_DAYS)) {
        return fail(res, `Keep audit entries forever (0) or for at least ${MIN_RETENTION_DAYS} days`, 422);
      }
    }
    if (req.params.key === 'ocr_engine' && !OCR_ENGINES.includes(req.body.value)) {
      return fail(res, `OCR engine must be one of: ${OCR_ENGINES.join(', ')}`, 422);
    }
    if (req.params.key === 'ocr_language' && !OCR_LANGUAGE_PATTERN.test(String(req.body.value))) {
      return fail(res, 'Enter OCR language codes like "eng" or "eng+por"', 422);
    }
    if (req.params.key === 'scan_bridge_url' && !/^https?:\/\/[^\s/]+(:\d+)?\/?$/.test(String(req.body.value))) {
      return fail(res, 'Enter the scan bridge address like http://127.0.0.1:7820', 422);
    }

    await pool.query('UPDATE system_settings SET setting_value = ? WHERE setting_key = ?', [String(req.body.value), req.params.key]);
    await logAudit({
      userId: req.user.id, action: 'Edit', recordType: 'system_setting', recordId: req.params.key,
      detail: `${before.setting_value} -> ${req.body.value}`, ip: req.ip,
    });
    return ok(res, null, 'Setting updated');
  })
);

module.exports = router;
