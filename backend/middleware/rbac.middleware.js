/**
 * middleware/rbac.middleware.js
 * Role-based module gate + generic role allow-list guard, mirroring the
 * prototype's per-module "Permitted roles" concept.
 */
const { pool } = require('../config/db');
const { fail } = require('../utils/apiResponse');
const { logAudit } = require('../services/audit.service');
const { HOME_COMPANY_ID } = require('../services/license.service');
const access = require('../services/access.service');

/** Restrict a route to an explicit list of role names. */
function allowRoles(...roles) {
  return (req, res, next) => {
    if (!req.user || !roles.includes(req.user.role)) {
      logAudit({
        userId: req.user ? req.user.id : null,
        action: 'Permission',
        recordType: 'route',
        recordId: req.originalUrl,
        detail: `Denied — role ${req.user ? req.user.role : 'anonymous'} not in [${roles.join(', ')}]`,
        ip: req.ip,
      });
      return fail(res, 'You do not have permission to perform this action', 403);
    }
    return next();
  };
}

/**
 * Restrict a route to a named module and action, checked against
 * role_module_permissions (cached — see services/access.service.js) and the
 * company's feature flags.
 *
 * `action` is one of view / create / edit / delete / export / configure.
 * For backwards compatibility `true` means edit and false/omitted view.
 */
function requireModuleAccess(moduleName, action = 'view') {
  const needed = action === true ? 'edit' : (action === false || action == null ? 'view' : action);
  return async (req, res, next) => {
    try {
      if (!await access.isModuleEnabled(req.user.companyId, moduleName)) {
        return fail(res, `The ${moduleLabel(moduleName)} module is turned off for your organisation`, 403, { disabledModule: access.MODULE_ALIASES[moduleName] || moduleName });
      }
      if (!await access.can(req.user, moduleName, needed)) {
        await logAudit({
          userId: req.user.id,
          action: 'Permission',
          recordType: 'module',
          recordId: moduleName,
          detail: `Denied ${needed} in module "${moduleName}"`,
          ip: req.ip,
        });
        return fail(res, needed === 'view'
          ? `Your role is not permitted to open ${moduleLabel(moduleName)}`
          : `Your role is not permitted to ${needed} in ${moduleLabel(moduleName)}`, 403);
      }
      return next();
    } catch (err) {
      return next(err);
    }
  };
}

/** 403 when a toggleable feature (e.g. sharing, comments) is turned off for the company. */
/**
 * Uploading documents. Normally a Capture & Scan permission; when the Capture
 * module is turned off, uploading still works for anyone who may create in
 * the Repository — so switching off scanning never switches off uploads.
 * `action`: 'create' (default) or 'edit' (e.g. OCR preview tools).
 */
function requireUploadAccess(action = 'create') {
  const viaCapture = requireModuleAccess('capture', action);
  const viaRepository = requireModuleAccess('repository', 'create');
  return async (req, res, next) => {
    try {
      const captureOn = await access.isModuleEnabled(req.user.companyId, 'capture');
      return (captureOn ? viaCapture : viaRepository)(req, res, next);
    } catch (err) {
      return next(err);
    }
  };
}

function requireFeature(moduleName) {
  return async (req, res, next) => {
    try {
      if (await access.isModuleEnabled(req.user.companyId, moduleName)) return next();
      return fail(res, `The ${moduleLabel(moduleName)} module is turned off for your organisation`, 403, { disabledModule: moduleName });
    } catch (err) {
      return next(err);
    }
  };
}

function moduleLabel(key) {
  const k = access.MODULE_ALIASES[key] || key;
  const m = access.MODULES.find((x) => x.key === k);
  return m ? m.label : key;
}

/**
 * Deployment-wide state — system settings, integrations (storage, SMTP,
 * SMS, AD, intake connectors), backups, the active watermark — exists once
 * per deployment, not per company, so only the company that owns the
 * deployment (HOME_COMPANY_ID, the one its license belongs to) may manage
 * it. Another company's System Administrator manages their own company's
 * records, users and roles, not the platform they all share.
 */
function isHomeCompany(user) {
  return Boolean(user) && Number(user.companyId) === HOME_COMPANY_ID;
}

function isHomeCompanyAdmin(user) {
  return isHomeCompany(user) && user.role === 'System Administrator';
}

function denyDeployment(req, res) {
  logAudit({
    userId: req.user ? req.user.id : null,
    action: 'Permission',
    recordType: 'route',
    recordId: req.originalUrl,
    detail: 'Denied — deployment-wide setting, home company only',
    ip: req.ip,
  });
  return fail(res, 'Only the organisation that runs this deployment can manage this', 403);
}

/** Restrict a route to users of the home company (combine with allowRoles/requireModuleAccess for role checks). */
function requireHomeCompany(req, res, next) {
  return isHomeCompany(req.user) ? next() : denyDeployment(req, res);
}

/** Restrict a route to the home company's System Administrators. */
function requireHomeCompanyAdmin(req, res, next) {
  return isHomeCompanyAdmin(req.user) ? next() : denyDeployment(req, res);
}

module.exports = { allowRoles, requireModuleAccess, requireUploadAccess, requireFeature, isHomeCompany, isHomeCompanyAdmin, requireHomeCompany, requireHomeCompanyAdmin };
