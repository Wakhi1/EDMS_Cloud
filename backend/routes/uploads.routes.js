/**
 * routes/uploads.routes.js
 * Resumable chunked uploads (services/uploadStaging.service.js).
 *
 *   POST   /api/uploads                     { fileName, mimeType, size, sha256?, chunkSize? } -> session
 *   GET    /api/uploads/:id                 session + which chunks arrived (to resume)
 *   PUT    /api/uploads/:id/chunks/:index   raw bytes of one chunk (application/octet-stream)
 *   POST   /api/uploads/:id/complete        join the chunks; then pass { uploadId } to a registration endpoint
 *   DELETE /api/uploads/:id                 abandon
 *
 * Only staging: what may be registered, where, is checked by the endpoint
 * that consumes the upload (documents, OCR preview, checklists).
 */
const express = require('express');

const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const staging = require('../services/uploadStaging.service');

const router = express.Router();
router.use(authenticate);

const handled = (res, err) => {
  if (err instanceof staging.UploadError) return fail(res, err.message, err.status);
  throw err;
};

router.post('/', asyncHandler(async (req, res) => {
  try {
    return ok(res, await staging.createSession(req.user, req.body || {}), 'Upload started', 201);
  } catch (err) {
    return handled(res, err);
  }
}));

router.get('/:id', asyncHandler(async (req, res) => {
  try {
    return ok(res, await staging.describe(await staging.getSession(req.user, req.params.id)));
  } catch (err) {
    return handled(res, err);
  }
}));

router.put(
  '/:id/chunks/:index',
  express.raw({ type: () => true, limit: staging.MAX_CHUNK + 1024 }),
  asyncHandler(async (req, res) => {
    try {
      return ok(res, await staging.putChunk(req.user, req.params.id, req.params.index, Buffer.isBuffer(req.body) ? req.body : null));
    } catch (err) {
      return handled(res, err);
    }
  })
);

router.post('/:id/complete', asyncHandler(async (req, res) => {
  try {
    return ok(res, await staging.complete(req.user, req.params.id), 'Upload complete');
  } catch (err) {
    return handled(res, err);
  }
}));

router.delete('/:id', asyncHandler(async (req, res) => {
  try {
    await staging.abort(req.user, req.params.id);
    return ok(res, null, 'Upload abandoned');
  } catch (err) {
    return handled(res, err);
  }
}));

module.exports = router;
