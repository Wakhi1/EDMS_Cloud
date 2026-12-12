/**
 * routes/ocr.routes.js
 * Background OCR jobs (services/ocrJobs.service.js).
 *
 *   POST   /api/ocr/jobs          { documentIds, force }  Run OCR on records (needs edit access to each)
 *   GET    /api/ocr/jobs          ?ids=1,2 | ?documentIds=3,4   progress of specific jobs / latest per record
 *   GET    /api/ocr/jobs/recent   queued, running and finished in the last hour
 *   DELETE /api/ocr/jobs/:id      cancel a job that hasn't started
 */
const express = require('express');
const { body, validationResult } = require('express-validator');

const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { requireModuleAccess } = require('../middleware/rbac.middleware');
const aclService = require('../services/acl.service');
const { getSettingBool } = require('../services/settings.service');
const ocrJobs = require('../services/ocrJobs.service');

const router = express.Router();
router.use(authenticate);

const idList = (v) => String(v || '').split(',').map((x) => Number(x.trim())).filter((n) => Number.isInteger(n) && n > 0).slice(0, 500);

router.post(
  '/jobs',
  requireModuleAccess('repository', 'edit'),
  [body('documentIds').isArray({ min: 1, max: 500 })],
  asyncHandler(async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) return fail(res, 'Validation failed', 422, errors.array());
    if (!await getSettingBool('ocr_manual_enabled', true)) {
      return fail(res, 'Running OCR on existing records is turned off (Settings → OCR & Scanning)', 403);
    }
    const allowed = [];
    const denied = [];
    for (const id of req.body.documentIds.map(Number)) {
      // eslint-disable-next-line no-await-in-loop
      if ((await aclService.effectiveCapabilities(req.user, id)).includes('edit')) allowed.push(id);
      else denied.push(id);
    }
    const result = await ocrJobs.enqueue({
      companyId: req.user.companyId, documentIds: allowed, userId: req.user.id, source: 'manual', force: req.body.force === true,
    });
    const jobs = result.jobs.length ? await ocrJobs.status(req.user.companyId, { jobIds: result.jobs }) : [];
    return ok(res, { jobs, denied, skipped: result.skipped }, `${jobs.length} record(s) queued for OCR${denied.length ? ` — ${denied.length} skipped (no edit access)` : ''}`, 202);
  })
);

router.get('/jobs/recent', requireModuleAccess('repository'), asyncHandler(async (req, res) => ok(res, await ocrJobs.recent(req.user.companyId))));

router.get('/jobs', requireModuleAccess('repository'), asyncHandler(async (req, res) => {
  const jobIds = idList(req.query.ids);
  const documentIds = idList(req.query.documentIds);
  return ok(res, await ocrJobs.status(req.user.companyId, { jobIds, documentIds }));
}));

router.delete('/jobs/:id', requireModuleAccess('repository', 'edit'), asyncHandler(async (req, res) => {
  const cancelled = await ocrJobs.cancel(req.user.companyId, Number(req.params.id));
  if (!cancelled) return fail(res, 'Only a job that has not started yet can be cancelled', 409);
  return ok(res, null, 'OCR cancelled');
}));

module.exports = router;
