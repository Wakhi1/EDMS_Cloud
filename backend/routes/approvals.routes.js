/**
 * routes/approvals.routes.js
 * "Awaiting my approval" inbox and approve/reject actions that advance a
 * document_workflow_instance to its next step (or completion).
 *
 * System Administrators also see every pending step in the company
 * (GET /api/approvals?scope=all) and may decide any step on the approver's
 * behalf (an override: a reason is required, and the step records who
 * decided it), or hand a step to someone else (POST /:id/reassign).
 */
const express = require('express');
const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { requireModuleAccess } = require('../middleware/rbac.middleware');
const { logAudit } = require('../services/audit.service');
const { advanceInstance } = require('../services/workflow.service');
const { hasSignature, snapshotSignatureForApproval } = require('../services/signature.service');
const { getSettingBool } = require('../services/settings.service');
const { embedSignatureIntoDocument } = require('../services/document.service');
const aclService = require('../services/acl.service');
const { isAdmin } = require('../services/access.service');

const VALID_SIGNATURE_PAGES = ['first', 'last'];
const VALID_SIGNATURE_POSITIONS = ['bottom-right', 'bottom-left', 'bottom-center', 'top-right', 'top-left'];

const router = express.Router();
router.use(authenticate);

/**
 * GET /api/approvals — items pending the current user's decision.
 * ?scope=all (System Administrators): every pending step in the company.
 */
router.get('/', requireModuleAccess('approvals'), asyncHandler(async (req, res) => {
  const all = req.query.scope === 'all';
  if (all && !isAdmin(req.user)) return fail(res, 'Only administrators can see every queue', 403);
  const [rows] = await pool.query(
    `SELECT wa.id AS approval_id, wa.instance_id, wa.step_id, wa.escalated_at, wa.created_at AS assigned_at,
            wa.approver_id, u.full_name AS approver_name, (wa.approver_id = ?) AS is_mine,
            d.id AS document_id, d.record_no, d.title, dt.name AS document_type,
            ws.step_name, ws.step_order, ws.sla_days, ws.requires_signature, dwi.started_at,
            w.name AS workflow_name, (SELECT COUNT(*) FROM workflow_steps s2 WHERE s2.workflow_id = ws.workflow_id) AS step_count
     FROM workflow_approvals wa
     JOIN document_workflow_instances dwi ON dwi.id = wa.instance_id
     JOIN documents d ON d.id = dwi.document_id
     JOIN workflow_steps ws ON ws.id = wa.step_id
     LEFT JOIN workflows w ON w.id = dwi.workflow_id
     LEFT JOIN users u ON u.id = wa.approver_id
     LEFT JOIN document_types dt ON dt.id = d.document_type_id
     WHERE wa.decision = 'pending' AND ${all ? 'wa.company_id = ?' : 'wa.approver_id = ?'}
     ORDER BY dwi.started_at ASC`,
    [req.user.id, all ? req.user.companyId : req.user.id]
  );
  return ok(res, rows.map((r) => ({ ...r, is_mine: Boolean(r.is_mine) })));
}));

async function decide(req, res, decision) {
  const { approvalId } = req.params;
  const { comment } = req.body;
  const admin = isAdmin(req.user);

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();

    const [[approval]] = await conn.query(
      `SELECT wa.*, dwi.document_id, dwi.workflow_id, ws.requires_signature
       FROM workflow_approvals wa
       JOIN document_workflow_instances dwi ON dwi.id = wa.instance_id
       JOIN workflow_steps ws ON ws.id = wa.step_id
       WHERE wa.id = ? AND wa.company_id = ? AND (wa.approver_id = ? OR ?) FOR UPDATE`,
      [approvalId, req.user.companyId, req.user.id, admin]
    );
    if (!approval) { await conn.rollback(); return fail(res, 'Approval item not found', 404); }
    if (approval.decision !== 'pending') { await conn.rollback(); return fail(res, 'This item has already been decided', 409); }
    const override = approval.approver_id !== req.user.id;
    if (override && !(comment && String(comment).trim())) {
      await conn.rollback();
      return fail(res, 'Give a reason when deciding a step on someone else\'s behalf', 422);
    }
    const [[approver]] = await conn.query('SELECT full_name FROM users WHERE id = ?', [approval.approver_id]);
    const overrideNote = override ? `[Administrator override for ${approver ? approver.full_name : `user #${approval.approver_id}`}] ` : '';

    // Granular permissions: a record-level grant without "approve" (e.g. view
    // only) stops this user approving it, even when a workflow step names them.
    if (decision === 'approved' && !admin && !(await aclService.effectiveCapabilities(req.user, approval.document_id)).includes('approve')) {
      await conn.rollback();
      return fail(res, 'Your permissions on this record do not include approving it — ask an administrator to grant "Approve", or reject / reassign the step', 403);
    }

    if (decision === 'approved' && approval.requires_signature && !(await hasSignature(req.user.id))) {
      await conn.rollback();
      return fail(res, 'Save a signature in Settings before approving this step', 400);
    }

    await conn.query(
      'UPDATE workflow_approvals SET decision = ?, comment = ?, decided_at = NOW(), decided_by = ?, is_override = ? WHERE id = ?',
      [decision, comment ? `${overrideNote}${comment}`.slice(0, 500) : null, req.user.id, override ? 1 : 0, approvalId]
    );
    // The decision (and its reason) joins the record's comment thread, tagged with the step.
    await conn.query(
      `INSERT INTO document_comments (company_id, document_id, user_id, body, kind, workflow_instance_id, workflow_step_id)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [approval.company_id, approval.document_id, req.user.id,
       overrideNote + (comment && String(comment).trim() ? String(comment).trim().slice(0, 5000) : (decision === 'approved' ? 'Approved' : 'Rejected')),
       decision === 'approved' ? 'approval' : 'rejection', approval.instance_id, approval.step_id]
    );

    if (decision === 'approved' && approval.requires_signature) {
      const savedSignature = await snapshotSignatureForApproval(conn, approval.id, approval.company_id, req.user.id);

      if (await getSettingBool('embed_approval_signatures', false)) {
        const { page, position } = req.body.signaturePlacement || {};
        await embedSignatureIntoDocument(conn, {
          documentId: approval.document_id, companyId: approval.company_id, userId: req.user.id,
          signatureBuffer: savedSignature.buffer,
          placement: {
            page: VALID_SIGNATURE_PAGES.includes(page) ? page : 'last',
            position: VALID_SIGNATURE_POSITIONS.includes(position) ? position : 'bottom-right',
          },
        });
      }
    }

    await advanceInstance({
      conn, instanceId: approval.instance_id, stepId: approval.step_id, workflowId: approval.workflow_id,
      documentId: approval.document_id, decision, comment, ip: req.ip,
    });

    await conn.commit();
    await logAudit({
      userId: req.user.id, action: 'Approve', recordType: 'document', recordId: approval.document_id, ip: req.ip,
      detail: override ? `${decision} — administrator override for ${approver ? approver.full_name : approval.approver_id}: ${comment}` : decision,
    });
    return ok(res, null, override ? `Item ${decision} on the approver's behalf` : `Item ${decision}`);
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}

/** POST /api/approvals/:approvalId/approve */
router.post('/:approvalId/approve', requireModuleAccess('approvals', true), asyncHandler((req, res) => decide(req, res, 'approved')));

/** POST /api/approvals/:approvalId/reject */
router.post('/:approvalId/reject', requireModuleAccess('approvals', true), asyncHandler((req, res) => decide(req, res, 'rejected')));

/**
 * POST /api/approvals/:approvalId/reassign { userId, reason } — System
 * Administrators hand a pending step to another active user of the company.
 */
router.post('/:approvalId/reassign', requireModuleAccess('approvals', true), asyncHandler(async (req, res) => {
  if (!isAdmin(req.user)) return fail(res, 'Only administrators can reassign a step', 403);
  const userId = Number(req.body.userId);
  const reason = String(req.body.reason || '').trim();
  if (!Number.isInteger(userId) || userId < 1) return fail(res, 'Choose who takes the step', 422);
  if (!reason) return fail(res, 'Give a reason for reassigning the step', 422);
  const [[approval]] = await pool.query(
    `SELECT wa.id, wa.approver_id, wa.decision, wa.instance_id, wa.step_id, dwi.document_id, u.full_name AS from_name
       FROM workflow_approvals wa JOIN document_workflow_instances dwi ON dwi.id = wa.instance_id
       LEFT JOIN users u ON u.id = wa.approver_id
      WHERE wa.id = ? AND wa.company_id = ?`,
    [req.params.approvalId, req.user.companyId]
  );
  if (!approval) return fail(res, 'Approval item not found', 404);
  if (approval.decision !== 'pending') return fail(res, 'This item has already been decided', 409);
  const [[target]] = await pool.query("SELECT id, full_name FROM users WHERE id = ? AND company_id = ? AND is_active = 1", [userId, req.user.companyId]);
  if (!target) return fail(res, 'That user is not an active user of this organisation', 422);
  if (target.id === approval.approver_id) return fail(res, `The step is already with ${target.full_name}`, 409);
  await pool.query('UPDATE workflow_approvals SET approver_id = ?, escalated_at = NULL WHERE id = ?', [target.id, approval.id]);
  await pool.query(
    `INSERT INTO document_comments (company_id, document_id, user_id, body, kind, workflow_instance_id, workflow_step_id)
     VALUES (?, ?, ?, ?, 'comment', ?, ?)`,
    [req.user.companyId, approval.document_id, req.user.id,
     `Step reassigned from ${approval.from_name || 'unknown'} to ${target.full_name}: ${reason}`.slice(0, 5000), approval.instance_id, approval.step_id]
  );
  await logAudit({
    userId: req.user.id, action: 'Edit', recordType: 'document', recordId: approval.document_id, ip: req.ip,
    detail: `Workflow step reassigned from ${approval.from_name} to ${target.full_name}: ${reason}`,
  });
  return ok(res, null, `Step reassigned to ${target.full_name}`);
}));

module.exports = router;
