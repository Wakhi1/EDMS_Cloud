/**
 * services/notifications.service.js
 * Writes in-app notification rows. Mirrors audit.service.js's safety
 * contract: a notification-write failure must never break the mutating
 * request that triggered it, so every error is caught and logged here,
 * never thrown to the caller.
 */
const { pool } = require('../config/db');
const logger = require('../config/logger');

async function createNotification({ userId, type, title, body = null, relatedRecordType = null, relatedRecordId = null }) {
  if (!userId) return; // e.g. no approver resolved for a role — nothing to notify
  try {
    // Derived from the recipient rather than threaded through every one of
    // this function's many callers across the app.
    const [[user]] = await pool.query('SELECT company_id FROM users WHERE id = ?', [userId]);
    if (!user) return;
    await pool.query(
      `INSERT INTO notifications (company_id, user_id, type, title, body, related_record_type, related_record_id)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [user.company_id, userId, type, title, body, relatedRecordType, relatedRecordId]
    );
  } catch (err) {
    logger.error('Failed to write notification', { error: err.message, userId, type });
  }
}

/**
 * Notify every active user in a named department (e.g. 'ICT' for
 * backup/restore events) — reuses createNotification per user rather than
 * a bulk-insert variant, since volume here is always small (one
 * department's staff).
 */
async function notifyDepartment(departmentName, { type, title, body = null, relatedRecordType = null, relatedRecordId = null }) {
  try {
    const [users] = await pool.query(
      `SELECT u.id FROM users u JOIN departments d ON d.id = u.department_id
       WHERE d.name = ? AND u.is_active = 1`,
      [departmentName]
    );
    await Promise.all(users.map((u) => createNotification({ userId: u.id, type, title, body, relatedRecordType, relatedRecordId })));
  } catch (err) {
    logger.error('Failed to notify department', { error: err.message, departmentName, type });
  }
}

/**
 * Notify every active user holding a named role in [companyId] (e.g.
 * 'Records Manager' for escalations) — mirrors notifyDepartment, just
 * joining roles instead of departments. Role names repeat across
 * companies, so the company is required; without one nobody is notified.
 */
async function notifyRole(roleName, { companyId, type, title, body = null, relatedRecordType = null, relatedRecordId = null }) {
  try {
    if (!companyId) throw new Error('notifyRole needs a companyId');
    const [users] = await pool.query(
      `SELECT u.id FROM users u JOIN roles r ON r.id = u.role_id
       WHERE r.name = ? AND u.company_id = ? AND u.is_active = 1`,
      [roleName, companyId]
    );
    await Promise.all(users.map((u) => createNotification({ userId: u.id, type, title, body, relatedRecordType, relatedRecordId })));
  } catch (err) {
    logger.error('Failed to notify role', { error: err.message, roleName, type });
  }
}

/**
 * Notify every active user whose role has edit access to a named module
 * (e.g. 'permissions' for access-request approvers) — mirrors notifyRole,
 * but resolves the role set dynamically from role_module_permissions
 * instead of a single hardcoded role name, since which roles can edit a
 * given module is admin-configurable via the Permission Matrix. Only
 * [companyId]'s users — required, without one nobody is notified.
 */
async function notifyModuleEditors(moduleName, { companyId, type, title, body = null, relatedRecordType = null, relatedRecordId = null }) {
  try {
    if (!companyId) throw new Error('notifyModuleEditors needs a companyId');
    const [users] = await pool.query(
      `SELECT DISTINCT u.id FROM users u
       JOIN role_module_permissions rmp ON rmp.role_id = u.role_id AND rmp.company_id = u.company_id
       WHERE rmp.module = ? AND rmp.can_edit = 1 AND u.company_id = ? AND u.is_active = 1`,
      [moduleName, companyId]
    );
    await Promise.all(users.map((u) => createNotification({ userId: u.id, type, title, body, relatedRecordType, relatedRecordId })));
  } catch (err) {
    logger.error('Failed to notify module editors', { error: err.message, moduleName, type });
  }
}

module.exports = { createNotification, notifyDepartment, notifyRole, notifyModuleEditors };
