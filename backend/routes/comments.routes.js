/**
 * routes/comments.routes.js
 * Discussion thread under each record: GET/POST/PUT/DELETE
 * /api/documents/:documentId/comments[/:commentId].
 *
 * Who may comment: anyone whose effective capabilities on the record
 * include "comment" (folder/document access + the role's Comments module
 * permission), and — always — a person with a pending approval on the
 * record, so approvers can discuss a step even without general comment
 * rights. Their comments are tagged with the workflow step. Approve/reject
 * decisions are added to the same thread by approvals.routes.js.
 *
 * Module key "comments" (can be turned off under Settings → Feature flags).
 */
const express = require('express');
const { body, validationResult } = require('express-validator');

const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { requireFeature } = require('../middleware/rbac.middleware');
const { logAudit } = require('../services/audit.service');
const { createNotification } = require('../services/notifications.service');
const aclService = require('../services/acl.service');

// Mounted under an authenticated router (documents/:documentId/comments).
const router = express.Router({ mergeParams: true });
router.use(requireFeature('comments'));

/** The caller's pending approval on this record, if any (newest first). */
async function pendingApproval(userId, documentId) {
  const [[row]] = await pool.query(
    `SELECT wa.instance_id, wa.step_id, ws.step_name
       FROM workflow_approvals wa
       JOIN document_workflow_instances dwi ON dwi.id = wa.instance_id
       JOIN workflow_steps ws ON ws.id = wa.step_id
      WHERE dwi.document_id = ? AND wa.approver_id = ? AND wa.decision = 'pending'
      ORDER BY wa.created_at DESC LIMIT 1`,
    [documentId, userId]
  );
  return row || null;
}

async function loadDocument(req, res) {
  const [[doc]] = await pool.query(
    'SELECT id, record_no, title, owner_id, company_id FROM documents WHERE id = ? AND company_id = ?',
    [req.params.documentId, req.user.companyId]
  );
  if (!doc) { fail(res, 'Record not found', 404); return null; }
  return doc;
}

/** GET /api/documents/:documentId/comments */
router.get('/', asyncHandler(async (req, res) => {
  const doc = await loadDocument(req, res);
  if (!doc) return undefined;
  const [caps, approval] = await Promise.all([aclService.effectiveCapabilities(req.user, doc.id), pendingApproval(req.user.id, doc.id)]);
  if (!caps.includes('view') && !approval) return fail(res, 'You do not have access to this record', 403);

  const [rows] = await pool.query(
    `SELECT c.id, c.document_id, c.user_id, c.parent_id, c.kind, c.workflow_instance_id, c.workflow_step_id,
            c.created_at, c.edited_at, c.deleted_at,
            IF(c.deleted_at IS NULL, c.body, NULL) AS body,
            u.full_name AS author_name, r.name AS author_role, ws.step_name
       FROM document_comments c
       JOIN users u ON u.id = c.user_id
       JOIN roles r ON r.id = u.role_id
       LEFT JOIN workflow_steps ws ON ws.id = c.workflow_step_id
      WHERE c.document_id = ? AND c.company_id = ?
      ORDER BY c.created_at ASC, c.id ASC`,
    [doc.id, req.user.companyId]
  );
  const canComment = caps.includes('comment') || Boolean(approval);
  return ok(res, {
    comments: rows.map((r) => ({ ...r, mine: Number(r.user_id) === Number(req.user.id) })),
    canComment,
    pendingStep: approval ? { instanceId: approval.instance_id, stepId: approval.step_id, stepName: approval.step_name } : null,
  });
}));

/** POST /api/documents/:documentId/comments — { body, parentId? } */
router.post('/', [body('body').trim().isLength({ min: 1, max: 5000 }), body('parentId').optional({ values: 'null' }).isInt()], asyncHandler(async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
  const doc = await loadDocument(req, res);
  if (!doc) return undefined;
  const [caps, approval] = await Promise.all([aclService.effectiveCapabilities(req.user, doc.id), pendingApproval(req.user.id, doc.id)]);
  if (!caps.includes('comment') && !approval) return fail(res, 'You are not permitted to comment on this record', 403);

  if (req.body.parentId) {
    const [[parent]] = await pool.query('SELECT id FROM document_comments WHERE id = ? AND document_id = ?', [req.body.parentId, doc.id]);
    if (!parent) return fail(res, 'The comment you replied to no longer exists', 422);
  }

  const [result] = await pool.query(
    `INSERT INTO document_comments (company_id, document_id, user_id, parent_id, body, kind, workflow_instance_id, workflow_step_id)
     VALUES (?, ?, ?, ?, ?, 'comment', ?, ?)`,
    [req.user.companyId, doc.id, req.user.id, req.body.parentId || null, req.body.body,
     approval ? approval.instance_id : null, approval ? approval.step_id : null]
  );
  await logAudit({ userId: req.user.id, companyId: req.user.companyId, action: 'Edit', recordType: 'document', recordId: doc.id, detail: `${doc.record_no}: comment added`, ip: req.ip });
  await notifyParticipants(doc, req.user, req.body.body);
  return ok(res, { id: result.insertId }, 'Comment added', 201);
}));

/** PUT /api/documents/:documentId/comments/:commentId — edit your own comment. */
router.put('/:commentId', [body('body').trim().isLength({ min: 1, max: 5000 })], asyncHandler(async (req, res) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
  const [[c]] = await pool.query(
    'SELECT id, user_id, kind, deleted_at FROM document_comments WHERE id = ? AND document_id = ? AND company_id = ?',
    [req.params.commentId, req.params.documentId, req.user.companyId]
  );
  if (!c || c.deleted_at) return fail(res, 'Comment not found', 404);
  if (Number(c.user_id) !== Number(req.user.id)) return fail(res, 'You can only edit your own comments', 403);
  if (c.kind !== 'comment') return fail(res, 'Approval decisions cannot be edited', 409);
  await pool.query('UPDATE document_comments SET body = ?, edited_at = NOW() WHERE id = ?', [req.body.body, c.id]);
  return ok(res, null, 'Comment updated');
}));

/** DELETE — your own comment, or any comment for a System Administrator. Kept as a "removed" placeholder. */
router.delete('/:commentId', asyncHandler(async (req, res) => {
  const [[c]] = await pool.query(
    'SELECT id, user_id, kind, deleted_at FROM document_comments WHERE id = ? AND document_id = ? AND company_id = ?',
    [req.params.commentId, req.params.documentId, req.user.companyId]
  );
  if (!c || c.deleted_at) return fail(res, 'Comment not found', 404);
  const mine = Number(c.user_id) === Number(req.user.id);
  if (!mine && req.user.role !== 'System Administrator') return fail(res, 'You can only remove your own comments', 403);
  if (c.kind !== 'comment') return fail(res, 'Approval decisions are part of the record and cannot be removed', 409);
  await pool.query('UPDATE document_comments SET deleted_at = NOW() WHERE id = ?', [c.id]);
  await logAudit({ userId: req.user.id, companyId: req.user.companyId, action: 'Delete', recordType: 'document', recordId: req.params.documentId, detail: `Comment #${c.id} removed`, ip: req.ip });
  return ok(res, null, 'Comment removed');
}));

/** Tell the record's owner and earlier commenters (not the author). */
async function notifyParticipants(doc, author, text) {
  const [rows] = await pool.query(
    'SELECT DISTINCT user_id FROM document_comments WHERE document_id = ? AND deleted_at IS NULL',
    [doc.id]
  );
  const ids = new Set([doc.owner_id, ...rows.map((r) => r.user_id)].map(Number));
  ids.delete(Number(author.id));
  const snippet = text.length > 140 ? `${text.slice(0, 137)}…` : text;
  await Promise.all([...ids].map((userId) => createNotification({
    userId,
    type: 'document_comment',
    title: `${author.fullName} commented on ${doc.record_no}`,
    body: snippet,
    relatedRecordType: 'document',
    relatedRecordId: doc.id,
  }).catch(() => {})));
}

module.exports = router;
