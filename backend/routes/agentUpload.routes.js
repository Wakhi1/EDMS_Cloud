/**
 * routes/agentUpload.routes.js
 * Upload surface for the local watched-folder agent (see /local-agent at
 * the repo root) — the piece that lets a folder on someone's own PC feed
 * this deployment now that the backend no longer shares a filesystem with
 * it (services/intake/watchedFolder.intake.js only sees paths under
 * WATCHED_INTAKE_ROOT on the server itself).
 *
 * Authenticated by a long-lived API key (middleware/apiKey.middleware.js)
 * rather than a JWT session — deliberately NOT behind auth.middleware.js's
 * authenticate, and mounted as its own router so it doesn't inherit
 * capture.routes.js's `router.use(authenticate)`. Reuses the exact same
 * registration pipeline as manual/device upload (services/capture/
 * batch.service.js), tagged with source 'watched_folder' either way.
 */
const express = require('express');

const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticateApiKey } = require('../middleware/apiKey.middleware');
const upload = require('../middleware/upload.middleware');
const { runBatch } = require('../services/capture/batch.service');
const { getIntegrationConfig } = require('../utils/integrationConfig');

const router = express.Router();

/**
 * Where an agent's upload is filed, first match wins:
 *   1. folderId sent by the agent (FOLDER_ID in its .env) — an override
 *   2. the destination set on this API key (Integrations → Local agent keys)
 *   3. the Watched Folder connector's destination (Integrations → Watched Folder)
 *   4. CAPTURE_DEFAULT_FOLDER_ID on the server
 * Only folders in the key's own company count; a stale/foreign id falls through.
 */
async function resolveDestination(req) {
  const watched = await getIntegrationConfig('watched_folder');
  const candidates = [req.body.folderId, req.apiKey.defaultFolderId, watched.defaultFolderId, process.env.CAPTURE_DEFAULT_FOLDER_ID]
    .map(Number)
    .filter((id) => Number.isInteger(id) && id > 0);
  for (const id of candidates) {
    // eslint-disable-next-line no-await-in-loop
    const [[folder]] = await pool.query('SELECT id FROM folders WHERE id = ? AND company_id = ?', [id, req.user.companyId]);
    if (folder) return folder.id;
  }
  return null;
}

/** POST /api/agent/upload — multipart, multiple files, X-Api-Key header. */
router.post(
  '/upload',
  authenticateApiKey,
  upload.array('files', 50),
  asyncHandler(async (req, res) => {
    if (!req.files || req.files.length === 0) return fail(res, 'At least one file is required', 400);

    const defaultFolderId = await resolveDestination(req);
    if (!defaultFolderId) {
      return fail(res, 'No destination folder is set for this agent. In the EDMS, open Integrations → Local agent keys (or Watched Folder) and choose a destination folder.', 422);
    }

    const result = await runBatch({
      source: 'watched_folder',
      files: req.files.map((f) => ({ fileName: f.originalname, buffer: f.buffer, mimeType: f.mimetype })),
      defaultFolderId,
      createdBy: req.user.id,
      ip: req.ip,
    });
    return ok(res, result, 'Batch uploaded', 201);
  })
);

module.exports = router;
