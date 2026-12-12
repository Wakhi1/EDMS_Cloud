/**
 * routes/index.js
 * Mounts every route module under /api/*. Each file owns one resource
 * area; there is no separate controllers layer — handlers live in the
 * route files and delegate shared logic to services/.
 */
const express = require('express');

const router = express.Router();

router.use('/auth', require('./auth.routes'));
router.use('/mfa', require('./mfa.routes'));
router.use('/users', require('./users.routes'));
router.use('/roles', require('./roles.routes'));
router.use('/folders', require('./folders.routes'));
// Comments sit under /documents/:id but have their own router (mounted
// first, behind authentication) so documents.routes.js stays about records.
router.use('/documents/:documentId/comments', require('../middleware/auth.middleware').authenticate, require('./comments.routes'));
router.use('/documents', require('./documents.routes'));
router.use('/clients', require('./clients.routes'));
router.use('/checklists', require('./checklists.routes'));
router.use('/ocr', require('./ocr.routes'));
router.use('/uploads', require('./uploads.routes'));
router.use('/people', require('./people.routes'));
router.use('/document-types', require('./document-types.routes'));
router.use('/record-indexes', require('./record-indexes.routes'));
router.use('/versions', require('./versions.routes'));
router.use('/permissions', require('./permissions.routes'));
router.use('/access-requests', require('./access-requests.routes'));
router.use('/approvals', require('./approvals.routes'));
router.use('/workflow', require('./workflow.routes'));
router.use('/audit', require('./audit.routes'));
router.use('/retention', require('./retention.routes'));
router.use('/notifications', require('./notifications.routes'));
router.use('/integrations', require('./integrations.routes'));
router.use('/reports', require('./reports.routes'));
router.use('/dashboard', require('./dashboard.routes'));
router.use('/search', require('./search.routes'));
router.use('/report-templates', require('./report-templates.routes'));
router.use('/capture-batches', require('./capture.routes'));
router.use('/departments', require('./departments.routes'));
router.use('/settings', require('./settings.routes'));
router.use('/watermark-templates', require('./watermark-templates.routes'));
router.use('/backup', require('./backup.routes'));
router.use('/license', require('./license.routes'));
router.use('/branding', require('./branding.routes'));
router.use('/sharing', require('./sharing.routes'));
router.use('/api-keys', require('./apiKeys.routes'));
router.use('/agent', require('./agentUpload.routes'));
router.use('/signature', require('./signature.routes'));

module.exports = router;
