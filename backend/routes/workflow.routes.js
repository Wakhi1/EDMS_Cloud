/**
 * routes/workflow.routes.js
 * Workflow Designer: define named workflows with ordered role-based
 * steps and per-step SLA, and start an instance against a document.
 */
const express = require('express');
const { body, validationResult } = require('express-validator');

const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { requireModuleAccess } = require('../middleware/rbac.middleware');
const { logAudit } = require('../services/audit.service');
const { startWorkflowInstance } = require('../services/workflow.service');
const aclService = require('../services/acl.service');
const { ownsAll, firstForeignReference, unknownReferenceMessage } = require('../utils/companyScope');

const router = express.Router();
router.use(authenticate);

/**
 * The first id in a workflow body that isn't this company's (trigger type/
 * folder, scheduled document, each step's roles/assignee/sub-workflow), as
 * an error message — or null when every reference is the caller's own.
 */
async function foreignWorkflowReference(companyId, body) {
  const steps = Array.isArray(body.steps) ? body.steps : [];
  const foreign = await firstForeignReference(companyId, {
    document_types: body.triggerDocTypeId,
    folders: body.triggerFolderId,
    documents: body.scheduleTargetDocumentId,
    roles: steps.flatMap((s) => [s.roleId, s.escalationRoleId]),
    users: steps.map((s) => s.assigneeUserId),
    workflows: steps.map((s) => s.subWorkflowId),
  });
  return foreign ? unknownReferenceMessage(foreign) : null;
}

/** GET /api/workflow */
router.get('/', requireModuleAccess('workflow'), asyncHandler(async (req, res) => {
  const [workflows] = await pool.query(
    `SELECT w.*, sd.record_no AS schedule_target_document_record_no, sd.title AS schedule_target_document_title
     FROM workflows w
     LEFT JOIN documents sd ON sd.id = w.schedule_target_document_id
     WHERE w.company_id = ?
     ORDER BY w.created_at DESC`,
    [req.user.companyId]
  );
  const [steps] = await pool.query(
    `SELECT ws.*, r.name AS role_name, er.name AS escalation_role_name, sw.name AS sub_workflow_name,
            au.full_name AS assignee_name
     FROM workflow_steps ws
     JOIN roles r ON r.id = ws.role_id
     LEFT JOIN roles er ON er.id = ws.escalation_role_id
     LEFT JOIN workflows sw ON sw.id = ws.sub_workflow_id
     LEFT JOIN users au ON au.id = ws.assignee_user_id
     WHERE ws.company_id = ?
     ORDER BY ws.workflow_id, ws.step_order`,
    [req.user.companyId]
  );
  const grouped = workflows.map((w) => ({ ...w, steps: steps.filter((s) => s.workflow_id === w.id) }));
  return ok(res, grouped);
}));

/**
 * POST /api/workflow — { name, triggerDocTypeId, triggerFolderId,
 * scheduleEnabled?, scheduleTargetDocumentId?, scheduleStartAt?,
 * scheduleRecurrence?, scheduleEndAt?, steps: [{ stepName, roleId,
 * slaDays, requiresSignature? }] }
 */
router.post(
  '/',
  requireModuleAccess('workflow', 'create'),
  [
    body('name').trim().notEmpty(),
    body('steps').isArray({ min: 1 }),
    body('scheduleEnabled').optional().isBoolean(),
    body('scheduleTargetDocumentId').optional({ nullable: true }).isInt(),
    body('scheduleStartAt').optional({ nullable: true }).isISO8601(),
    body('scheduleRecurrence').optional({ nullable: true }).isIn(['once', 'daily', 'weekly', 'monthly', 'yearly']),
    body('scheduleEndAt').optional({ nullable: true }).isISO8601(),
  ],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());

    const {
      name, triggerDocTypeId, triggerFolderId, steps,
      scheduleEnabled, scheduleTargetDocumentId, scheduleStartAt, scheduleRecurrence, scheduleEndAt,
    } = req.body;

    if (scheduleEnabled && (!scheduleTargetDocumentId || !scheduleStartAt || !scheduleRecurrence)) {
      return fail(res, 'A scheduled workflow needs a target document, a start date/time, and a recurrence', 422);
    }
    const foreign = await foreignWorkflowReference(req.user.companyId, req.body);
    if (foreign) return fail(res, foreign, 422);

    const conn = await pool.getConnection();
    try {
      await conn.beginTransaction();
      const [wf] = await conn.query(
        `INSERT INTO workflows
           (company_id, name, trigger_doc_type_id, trigger_folder_id, created_by,
            schedule_enabled, schedule_target_document_id, schedule_start_at, schedule_recurrence, schedule_end_at, schedule_next_run_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          req.user.companyId, name, triggerDocTypeId || null, triggerFolderId || null, req.user.id,
          scheduleEnabled ? 1 : 0, scheduleTargetDocumentId || null, scheduleStartAt || null, scheduleRecurrence || null, scheduleEndAt || null,
          scheduleEnabled ? scheduleStartAt : null,
        ]
      );
      for (let i = 0; i < steps.length; i += 1) {
        const s = steps[i];
        // eslint-disable-next-line no-await-in-loop
        await conn.query(
          `INSERT INTO workflow_steps (company_id, workflow_id, step_order, step_name, role_id, assignee_user_id, sla_days, escalation_role_id, sub_workflow_id, requires_signature)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
          [req.user.companyId, wf.insertId, i + 1, s.stepName, s.roleId, s.assigneeUserId || null, s.slaDays || 2, s.escalationRoleId || null, s.subWorkflowId || null, s.requiresSignature ? 1 : 0]
        );
      }
      await conn.commit();
      await logAudit({ userId: req.user.id, action: 'Create', recordType: 'workflow', recordId: wf.insertId, detail: name, ip: req.ip });
      return ok(res, { id: wf.insertId }, 'Workflow saved', 201);
    } catch (err) {
      await conn.rollback();
      throw err;
    } finally {
      conn.release();
    }
  })
);

/**
 * PUT /api/workflow/:id — { name?, isActive?, steps? }.
 *
 * Replacing steps updates existing rows in place by position (instead of
 * dropping and re-inserting the whole set) so a step's id survives an edit
 * — `workflow_approvals.step_id` and `document_workflow_instances.
 * current_step_id` FK to `workflow_steps.id` with no cascade, so a blind
 * delete-then-reinsert 500s the moment any step has ever been actioned by a
 * real approval. Only the steps beyond the new count are actually deleted
 * (shrinking the list); if one of those still has approval history, the
 * FK violation is caught and surfaced as a clean 409 instead of a 500.
 */
router.put(
  '/:id',
  requireModuleAccess('workflow', true),
  [
    body('name').optional().trim().notEmpty(),
    body('steps').optional().isArray({ min: 1 }),
    body('scheduleEnabled').optional().isBoolean(),
    body('scheduleTargetDocumentId').optional({ nullable: true }).isInt(),
    body('scheduleStartAt').optional({ nullable: true }).isISO8601(),
    body('scheduleRecurrence').optional({ nullable: true }).isIn(['once', 'daily', 'weekly', 'monthly', 'yearly']),
    body('scheduleEndAt').optional({ nullable: true }).isISO8601(),
  ],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());

    const [[workflow]] = await pool.query(
      `SELECT id, schedule_enabled, schedule_target_document_id, schedule_start_at, schedule_recurrence, schedule_end_at
       FROM workflows WHERE id = ? AND company_id = ?`,
      [req.params.id, req.user.companyId]
    );
    if (!workflow) return fail(res, 'Workflow not found', 404);
    const foreign = await foreignWorkflowReference(req.user.companyId, req.body);
    if (foreign) return fail(res, foreign, 422);

    const {
      name, isActive, steps,
      scheduleEnabled, scheduleTargetDocumentId, scheduleStartAt, scheduleRecurrence, scheduleEndAt,
    } = req.body;
    if (Array.isArray(steps) && steps.some((s) => Number(s.subWorkflowId) === Number(req.params.id))) {
      return fail(res, 'A workflow step cannot reference its own workflow as a sub-workflow', 422);
    }

    // Schedule fields are interdependent (schedule_next_run_at depends on
    // the merged enabled/start-date/recurrence combination), so they're
    // resolved here in JS rather than via per-column SQL COALESCE like
    // name/isActive above.
    const mergedScheduleEnabled = scheduleEnabled !== undefined ? !!scheduleEnabled : !!workflow.schedule_enabled;
    const mergedScheduleTargetDocumentId = scheduleTargetDocumentId !== undefined ? scheduleTargetDocumentId : workflow.schedule_target_document_id;
    const mergedScheduleStartAt = scheduleStartAt !== undefined ? scheduleStartAt : workflow.schedule_start_at;
    const mergedScheduleRecurrence = scheduleRecurrence !== undefined ? scheduleRecurrence : workflow.schedule_recurrence;
    const mergedScheduleEndAt = scheduleEndAt !== undefined ? scheduleEndAt : workflow.schedule_end_at;
    if (mergedScheduleEnabled && (!mergedScheduleTargetDocumentId || !mergedScheduleStartAt || !mergedScheduleRecurrence)) {
      return fail(res, 'A scheduled workflow needs a target document, a start date/time, and a recurrence', 422);
    }
    const scheduleFieldsChanged = [scheduleEnabled, scheduleTargetDocumentId, scheduleStartAt, scheduleRecurrence, scheduleEndAt]
      .some((v) => v !== undefined);

    const conn = await pool.getConnection();
    let stepDeleteConflict = false;
    try {
      await conn.beginTransaction();
      await conn.query(
        `UPDATE workflows SET name = COALESCE(?, name), is_active = COALESCE(?, is_active)${scheduleFieldsChanged ? `,
               schedule_enabled = ?, schedule_target_document_id = ?, schedule_start_at = ?, schedule_recurrence = ?, schedule_end_at = ?,
               schedule_next_run_at = ?` : ''}
         WHERE id = ?`,
        scheduleFieldsChanged
          ? [
              name || null, isActive !== undefined ? (isActive ? 1 : 0) : null,
              mergedScheduleEnabled ? 1 : 0, mergedScheduleTargetDocumentId || null, mergedScheduleStartAt || null,
              mergedScheduleRecurrence || null, mergedScheduleEndAt || null,
              mergedScheduleEnabled ? mergedScheduleStartAt : null,
              req.params.id,
            ]
          : [name || null, isActive !== undefined ? (isActive ? 1 : 0) : null, req.params.id]
      );
      if (Array.isArray(steps)) {
        const [existing] = await conn.query(
          'SELECT id FROM workflow_steps WHERE workflow_id = ? ORDER BY step_order',
          [req.params.id]
        );
        for (let i = 0; i < steps.length; i += 1) {
          const s = steps[i];
          if (i < existing.length) {
            // eslint-disable-next-line no-await-in-loop
            await conn.query(
              `UPDATE workflow_steps SET step_order = ?, step_name = ?, role_id = ?, assignee_user_id = ?, sla_days = ?, escalation_role_id = ?, sub_workflow_id = ?, requires_signature = ?
               WHERE id = ?`,
              [i + 1, s.stepName, s.roleId, s.assigneeUserId || null, s.slaDays || 2, s.escalationRoleId || null, s.subWorkflowId || null, s.requiresSignature ? 1 : 0, existing[i].id]
            );
          } else {
            // eslint-disable-next-line no-await-in-loop
            await conn.query(
              `INSERT INTO workflow_steps (company_id, workflow_id, step_order, step_name, role_id, assignee_user_id, sla_days, escalation_role_id, sub_workflow_id, requires_signature)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
              [req.user.companyId, req.params.id, i + 1, s.stepName, s.roleId, s.assigneeUserId || null, s.slaDays || 2, s.escalationRoleId || null, s.subWorkflowId || null, s.requiresSignature ? 1 : 0]
            );
          }
        }
        if (existing.length > steps.length) {
          const surplusIds = existing.slice(steps.length).map((s) => s.id);
          try {
            await conn.query('DELETE FROM workflow_steps WHERE id IN (?)', [surplusIds]);
          } catch (err) {
            if (err.code === 'ER_ROW_IS_REFERENCED_2' || err.code === 'ER_ROW_IS_REFERENCED') {
              stepDeleteConflict = true;
            } else {
              throw err;
            }
          }
        }
      }
      if (stepDeleteConflict) {
        await conn.rollback();
      } else {
        await conn.commit();
      }
    } catch (err) {
      await conn.rollback();
      throw err;
    } finally {
      conn.release();
    }

    if (stepDeleteConflict) {
      return fail(res, 'Cannot remove a step that already has approval history — only steps after it in the list can be trimmed', 409);
    }

    await logAudit({ userId: req.user.id, action: 'Edit', recordType: 'workflow', recordId: req.params.id, ip: req.ip });
    return ok(res, null, 'Workflow updated');
  })
);

/** DELETE /api/workflow/:id — refuses if any instance is still in flight. */
router.delete('/:id', requireModuleAccess('workflow', 'delete'), asyncHandler(async (req, res) => {
  const [[workflow]] = await pool.query('SELECT id, name FROM workflows WHERE id = ? AND company_id = ?', [req.params.id, req.user.companyId]);
  if (!workflow) return fail(res, 'Workflow not found', 404);

  const [[{ activeCount }]] = await pool.query(
    `SELECT COUNT(*) AS activeCount FROM document_workflow_instances WHERE workflow_id = ? AND completed_at IS NULL`,
    [req.params.id]
  );
  if (activeCount > 0) return fail(res, 'Cannot delete a workflow with instances still in progress', 409);

  await pool.query('DELETE FROM workflows WHERE id = ?', [req.params.id]);
  await logAudit({ userId: req.user.id, action: 'Delete', recordType: 'workflow', recordId: req.params.id, detail: workflow.name, ip: req.ip });
  return ok(res, null, 'Workflow deleted');
}));

/** The record's workflow run still in progress, if any. */
async function runningInstance(documentId) {
  const [[row]] = await pool.query(
    `SELECT i.id, w.name FROM document_workflow_instances i JOIN workflows w ON w.id = i.workflow_id
      WHERE i.document_id = ? AND i.status = 'in_progress' ORDER BY i.id DESC LIMIT 1`,
    [documentId]
  );
  return row || null;
}

/**
 * POST /api/workflow/:workflowId/start-bulk — { documentIds: [..] }
 * Routes many records into a workflow straight from the repository.
 * Records the caller can't view, that are disposed/archived, or that are
 * already in a running workflow are skipped and reported back.
 */
router.post(
  '/:workflowId/start-bulk',
  requireModuleAccess('workflow', true),
  [body('documentIds').isArray({ min: 1, max: 500 }), body('documentIds.*').isInt({ min: 1 })],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
    const { workflowId } = req.params;
    const [[wf]] = await pool.query('SELECT id, name, is_active FROM workflows WHERE id = ? AND company_id = ?', [workflowId, req.user.companyId]);
    if (!wf) return fail(res, 'Workflow not found', 404);
    if (!wf.is_active) return fail(res, `Workflow "${wf.name}" is inactive`, 409);
    const [[{ steps }]] = await pool.query('SELECT COUNT(*) AS steps FROM workflow_steps WHERE workflow_id = ?', [workflowId]);
    if (!steps) return fail(res, 'Workflow has no steps configured', 400);

    const ids = [...new Set(req.body.documentIds.map(Number))];
    const [docs] = await pool.query('SELECT id, record_no, status FROM documents WHERE company_id = ? AND id IN (?)', [req.user.companyId, ids]);
    const started = [];
    const skipped = [];
    for (const doc of docs) {
      if (doc.status === 'disposed' || doc.status === 'archived') { skipped.push(`${doc.record_no}: ${doc.status}`); continue; }
      // eslint-disable-next-line no-await-in-loop
      if (!(await aclService.effectiveCapabilities(req.user, doc.id)).includes('view')) { skipped.push(`${doc.record_no}: no access`); continue; }
      // eslint-disable-next-line no-await-in-loop
      const running = await runningInstance(doc.id);
      if (running) { skipped.push(`${doc.record_no}: already in "${running.name}"`); continue; }
      // eslint-disable-next-line no-await-in-loop
      const instanceId = await startWorkflowInstance({ workflowId: wf.id, documentId: doc.id, userId: req.user.id, ip: req.ip });
      started.push({ documentId: doc.id, recordNo: doc.record_no, instanceId });
    }
    await logAudit({
      userId: req.user.id, action: 'Edit', recordType: 'workflow', recordId: wf.id,
      detail: `Routed ${started.length} record(s) to "${wf.name}"${skipped.length ? `, ${skipped.length} skipped` : ''}`, ip: req.ip,
    });
    return ok(res, { started: started.length, instances: started, skipped, missing: ids.length - docs.length }, `${started.length} record(s) routed`);
  })
);

/** POST /api/workflow/:workflowId/start/:documentId — begins an instance at step 1. */
router.post('/:workflowId/start/:documentId', requireModuleAccess('workflow', true), asyncHandler(async (req, res) => {
  const { workflowId, documentId } = req.params;
  if (!await ownsAll(req.user.companyId, 'workflows', workflowId) || !await ownsAll(req.user.companyId, 'documents', documentId)) {
    return fail(res, 'Workflow or record not found', 404);
  }
  const running = await runningInstance(documentId);
  if (running) return fail(res, `This record is already in the "${running.name}" workflow`, 409);
  try {
    const instanceId = await startWorkflowInstance({ workflowId, documentId, userId: req.user.id, ip: req.ip });
    return ok(res, { instanceId }, 'Workflow started', 201);
  } catch (err) {
    if (err.message === 'Workflow has no steps configured') return fail(res, err.message, 400);
    throw err;
  }
}));

module.exports = router;
