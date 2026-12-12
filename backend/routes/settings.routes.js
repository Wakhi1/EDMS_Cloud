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
const access = require('../services/access.service');
const { getLicensedCompany } = require('../services/license.service');

const { MIN_RETENTION_DAYS } = require('../services/audit/retention.scheduler');
const { getSetting, getSettingBool, getSettingInt } = require('../services/settings.service');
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
/**
 * GET /api/settings/my-access — what the signed-in user may do: module
 * actions, data/config scope and the company's turned-off modules. The app
 * uses it to hide menus and buttons; the server still checks every call.
 */
router.get('/my-access', asyncHandler(async (req, res) => ok(res, await access.summary(req.user))));

/** GET /api/settings/features — every module with whether it is on and whether it can be turned off. */
router.get('/features', asyncHandler(async (req, res) => {
  const disabled = await access.disabledModules(req.user.companyId);
  const toggleable = new Set(access.TOGGLEABLE_MODULES);
  const known = [...access.MODULES, { key: 'sharing', label: 'Share links', group: 'Records' }];
  return ok(res, known.map((m) => ({ ...m, toggleable: toggleable.has(m.key), enabled: !disabled.has(m.key) })));
}));

/**
 * PUT /api/settings/features — { module, enabled } (System Administrator).
 * Per company: turning a module off hides it and blocks its API for this
 * organisation only; nothing else is affected and no data is removed.
 */
router.put(
  '/features',
  allowRoles('System Administrator'),
  [body('module').isIn(access.TOGGLEABLE_MODULES), body('enabled').isBoolean()],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
    const enabled = req.body.enabled === true || req.body.enabled === 'true';
    await pool.query(
      `INSERT INTO company_feature_flags (company_id, module, enabled, updated_by) VALUES (?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE enabled = VALUES(enabled), updated_by = VALUES(updated_by)`,
      [req.user.companyId, req.body.module, enabled ? 1 : 0, req.user.id]
    );
    access.invalidateAccess();
    await logAudit({
      userId: req.user.id, companyId: req.user.companyId, action: 'Edit', recordType: 'feature_flag', recordId: req.body.module,
      detail: `Module "${req.body.module}" turned ${enabled ? 'on' : 'off'}`, ip: req.ip,
    });
    return ok(res, null, `Module turned ${enabled ? 'on' : 'off'}`);
  })
);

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
    ocrOnUpload: await getSettingBool('ocr_on_upload', true),
    ocrManualEnabled: await getSettingBool('ocr_manual_enabled', true),
    uploadMaxMb: await getSettingInt('upload_max_mb', 500),
    checklistAutoRename: await getSettingBool('checklist_auto_rename', false),
  });
}));

/**
 * user_preferences.ui_config holds the granular appearance settings
 * (frontend core/theme/ui_config.dart) as JSON text. Added lazily the first
 * time it's needed so a deployment that hasn't run
 * scripts/migrate-ui-config.js keeps working; memoised per process.
 */
let uiConfigColumnReady = null;
function ensureUiConfigColumn() {
  if (!uiConfigColumnReady) {
    uiConfigColumnReady = (async () => {
      const [[row]] = await pool.query(
        `SELECT COUNT(*) AS n FROM information_schema.COLUMNS
          WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'user_preferences' AND COLUMN_NAME = 'ui_config'`
      );
      if (row.n === 0) await pool.query('ALTER TABLE user_preferences ADD COLUMN ui_config MEDIUMTEXT NULL');
    })().catch((err) => {
      uiConfigColumnReady = null; // retry on the next request
      throw err;
    });
  }
  return uiConfigColumnReady;
}

const UI_CONFIG_MAX_BYTES = 16 * 1024;

/** GET /api/settings/me/preferences — per-user appearance/UX settings. Registered before PUT /:key (a wildcard route) so it isn't shadowed. */
router.get('/me/preferences', asyncHandler(async (req, res) => {
  await ensureUiConfigColumn();
  const [[row]] = await pool.query('SELECT theme_mode, density, ui_config FROM user_preferences WHERE user_id = ?', [req.user.id]);
  if (!row) return ok(res, { theme_mode: 'system', density: 'comfortable', ui_config: null });
  let uiConfig = null;
  try {
    uiConfig = row.ui_config ? JSON.parse(row.ui_config) : null;
  } catch (_) {
    uiConfig = null;
  }
  return ok(res, { theme_mode: row.theme_mode, density: row.density, ui_config: uiConfig });
}));

/** PUT /api/settings/me/preferences — { themeMode?, density?, uiConfig? } */
router.put(
  '/me/preferences',
  [
    body('themeMode').optional().isIn(['system', 'light', 'dark']),
    body('density').optional().isIn(['comfortable', 'compact']),
    body('uiConfig').optional().isObject(),
  ],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());

    const { themeMode, density, uiConfig } = req.body;

    // A flat map of setting name -> scalar. The client re-validates every
    // key and range on load, so the server only bounds shape and size.
    let uiConfigJson = null;
    if (uiConfig !== undefined) {
      const clean = {};
      for (const [k, v] of Object.entries(uiConfig)) {
        if (/^[A-Za-z0-9_.]{1,64}$/.test(k) && ['string', 'number', 'boolean'].includes(typeof v)) clean[k] = v;
      }
      uiConfigJson = JSON.stringify(clean);
      if (Buffer.byteLength(uiConfigJson) > UI_CONFIG_MAX_BYTES) return fail(res, 'Appearance settings are too large.', 422);
      await ensureUiConfigColumn();
    }

    const withUi = uiConfigJson !== null;
    await pool.query(
      `INSERT INTO user_preferences (user_id, company_id, theme_mode, density${withUi ? ', ui_config' : ''})
       VALUES (?, ?, COALESCE(?, 'system'), COALESCE(?, 'comfortable')${withUi ? ', ?' : ''})
       ON DUPLICATE KEY UPDATE
         theme_mode = COALESCE(?, theme_mode),
         density = COALESCE(?, density)${withUi ? ', ui_config = VALUES(ui_config)' : ''}`,
      [
        req.user.id, req.user.companyId, themeMode || null, density || null,
        ...(withUi ? [uiConfigJson] : []),
        themeMode || null, density || null,
      ]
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

    const company = await getLicensedCompany();
    if (!company) return fail(res, 'This deployment has no active license to update branding for.', 409);
    const { licenseKey } = company;
    const verification = company;

    const baseUrl = process.env.PLATFORM_PROVIDER_BASE_URL;
    if (!baseUrl) return fail(res, 'This deployment is not configured to reach Docsecure’s licensing platform.', 502);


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
      return fail(res, 'Could not reach Docsecure’s licensing platform.', 502);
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
    if (['ocr_on_upload', 'ocr_manual_enabled', 'checklist_auto_rename'].includes(req.params.key) && !['true', 'false'].includes(String(req.body.value))) {
      return fail(res, 'Value must be true or false', 422);
    }
    if (req.params.key === 'upload_max_mb') {
      const mb = Number(req.body.value);
      if (!Number.isInteger(mb) || mb < 1 || mb > 10240) return fail(res, 'Enter a whole number of MB between 1 and 10240', 422);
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
