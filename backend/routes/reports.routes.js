/**
 * routes/reports.routes.js
 * Aggregate reporting used by the Reports screen — records by status/
 * department/category/folder/classification, storage capacity, capture
 * automation health, records-captured trend, claim turnaround, retention/
 * disposal status, and audit activity — plus GET /summary's headline KPIs,
 * period-over-period comparison and generated key findings. Every
 * document-based endpoint accepts the same optional filters (from/to/
 * departmentId/documentTypeId/folderId/classification) via
 * services/reports.service.js so the whole screen can be sliced consistently.
 *
 * RBAC: the 'reports' module gates the router; every query is scoped to the
 * caller's company, document counts include only records the caller may
 * open (document ACLs), and the audit sections additionally need the
 * 'audit' module (reports.service.js#SECTION_MODULES).
 */
const express = require('express');
const { pool } = require('../config/db');
const { ok, fail } = require('../utils/apiResponse');
const asyncHandler = require('../utils/asyncHandler');
const { authenticate } = require('../middleware/auth.middleware');
const { requireModuleAccess } = require('../middleware/rbac.middleware');
const { getSettingInt } = require('../services/settings.service');
const {
  buildDocumentFilters, REPORT_SECTIONS, REPORT_SECTION_KEYS, allowedSectionKeys,
} = require('../services/reports.service');
const { viewableModules, docScope, change } = require('../services/insights.service');
const { toCsv, toXlsxBuffer, toPdfBuffer } = require('../utils/exportTable');
const { logAudit } = require('../services/audit.service');
const aclService = require('../services/acl.service');
const { getHomeBrandingWithLogo } = require('../services/branding.service');
const signatureService = require('../services/signature.service');

const router = express.Router();
router.use(authenticate);
router.use(requireModuleAccess('reports'));

/** Resolves the caller's record scope and allowed sections once per request. */
router.use(asyncHandler(async (req, res, next) => {
  const [accessible, modules] = await Promise.all([aclService.accessibleDocumentIds(req.user), viewableModules(req.user)]);
  req.reportScope = docScope(req.user, accessible);
  req.reportSections = allowedSectionKeys(modules);
  next();
}));

/** Gate for sections that need more than 'reports' (see SECTION_MODULES). */
const requireSection = (key) => (req, res, next) => (req.reportSections.includes(key)
  ? next()
  : fail(res, 'Your role is not permitted to view this report section', 403));

/** created_at range on a non-document table, scoped to the company. */
function companyDateWhere(req, column = 'created_at', alias = '') {
  const prefix = alias ? `${alias}.` : '';
  const clauses = [`${prefix}company_id = ?`];
  const params = [req.user.companyId];
  if (req.query.from) { clauses.push(`${prefix}${column} >= ?`); params.push(req.query.from); }
  if (req.query.to) { clauses.push(`${prefix}${column} <= ?`); params.push(`${req.query.to} 23:59:59`); }
  return { where: `WHERE ${clauses.join(' AND ')}`, params };
}

/** Inclusive end-of-day for a yyyy-MM-dd `to`, so a range ending today includes today. */
function docFilters(req, query = req.query) {
  return buildDocumentFilters({ ...query, to: query.to ? `${query.to} 23:59:59` : undefined }, req.reportScope);
}

/** GET /api/reports/by-status */
router.get('/by-status', asyncHandler(async (req, res) => {
  const { where, params } = docFilters(req);
  const [rows] = await pool.query(`SELECT d.status, COUNT(*) AS total FROM documents d ${where} GROUP BY d.status`, params);
  return ok(res, rows.map((r) => ({ status: r.status, total: Number(r.total) })));
}));

/** GET /api/reports/by-department */
router.get('/by-department', asyncHandler(async (req, res) => {
  const { where, params } = docFilters(req);
  const [rows] = await pool.query(
    `SELECT dep.name AS department, COUNT(*) AS total
     FROM documents d LEFT JOIN departments dep ON dep.id = d.department_id
     ${where} GROUP BY dep.name ORDER BY total DESC`,
    params
  );
  return ok(res, rows);
}));

/** GET /api/reports/by-category — document counts + total current-version size by document type. */
router.get('/by-category', asyncHandler(async (req, res) => {
  const { where, params } = docFilters(req);
  const [rows] = await pool.query(
    `SELECT dt.name AS category, COUNT(*) AS total, COALESCE(SUM(v.size_bytes), 0) AS totalBytes
     FROM documents d
     JOIN document_types dt ON dt.id = d.document_type_id
     LEFT JOIN document_versions v ON v.id = d.current_version_id
     ${where} GROUP BY dt.name ORDER BY total DESC`,
    params
  );
  return ok(res, rows);
}));

/** GET /api/reports/by-folder — document counts + total current-version size by folder ("folder capacity"), top 15 by volume. */
router.get('/by-folder', asyncHandler(async (req, res) => {
  const { where, params } = docFilters(req);
  const [rows] = await pool.query(
    `SELECT f.path AS folder, COUNT(*) AS total, COALESCE(SUM(v.size_bytes), 0) AS totalBytes
     FROM documents d
     JOIN folders f ON f.id = d.folder_id
     LEFT JOIN document_versions v ON v.id = d.current_version_id
     ${where} GROUP BY f.path ORDER BY total DESC LIMIT 15`,
    params
  );
  return ok(res, rows);
}));

/** GET /api/reports/by-classification — document counts by classification level. */
router.get('/by-classification', asyncHandler(async (req, res) => {
  const { where, params } = docFilters(req);
  const [rows] = await pool.query(
    `SELECT d.classification, COUNT(*) AS total FROM documents d ${where} GROUP BY d.classification ORDER BY total DESC`,
    params
  );
  return ok(res, rows);
}));

async function capacityFor(req) {
  const [[{ usedBytes, objectCount }]] = await pool.query(
    'SELECT COALESCE(SUM(size_bytes), 0) AS usedBytes, COUNT(*) AS objectCount FROM document_storage_objects WHERE company_id = ?',
    [req.user.companyId]
  );
  const [[{ documentCount }]] = await pool.query(`SELECT COUNT(*) AS documentCount FROM documents d WHERE ${req.reportScope.sql}`, req.reportScope.params);
  const capacityBytes = await getSettingInt('storage_capacity_bytes', 107374182400);
  return { usedBytes: Number(usedBytes), objectCount: Number(objectCount), documentCount: Number(documentCount), capacityBytes };
}

/**
 * GET /api/reports/capacity — real storage usage (SUM of every stored
 * object, all versions, not just current) against the admin-configured
 * storage_capacity_bytes setting. Deliberately unfiltered by the document
 * filters — a point-in-time company total.
 */
router.get('/capacity', asyncHandler(async (req, res) => ok(res, await capacityFor(req))));

/** GET /api/reports/captured-over-time — documents registered per month, a growth trend. */
router.get('/captured-over-time', asyncHandler(async (req, res) => {
  const { where, params } = docFilters(req);
  const [rows] = await pool.query(
    `SELECT DATE_FORMAT(d.created_at, '%Y-%m') AS month, COUNT(*) AS total
     FROM documents d ${where} GROUP BY month ORDER BY month`,
    params
  );
  return ok(res, rows);
}));

/** GET /api/reports/capture-by-source — intake health: volume and average success rate per capture channel. */
router.get('/capture-by-source', asyncHandler(async (req, res) => {
  const { where, params } = companyDateWhere(req);
  const [rows] = await pool.query(
    `SELECT source, COUNT(*) AS total, ROUND(AVG(success_rate), 1) AS avgSuccessRate
     FROM capture_batches ${where} GROUP BY source ORDER BY total DESC`,
    params
  );
  return ok(res, rows.map((r) => ({ ...r, total: Number(r.total), avgSuccessRate: Number(r.avgSuccessRate) })));
}));

/** GET /api/reports/retention-status — documents per retention class, with how many have reached disposal. */
router.get('/retention-status', asyncHandler(async (req, res) => {
  const { where, params } = docFilters(req);
  const [rows] = await pool.query(
    `SELECT COALESCE(rc.name, 'No retention class') AS retentionClass,
            COUNT(*) AS total, SUM(d.status = 'disposed') AS disposed
     FROM documents d LEFT JOIN retention_classes rc ON rc.id = d.retention_class_id
     ${where} GROUP BY rc.name ORDER BY total DESC`,
    params
  );
  return ok(res, rows.map((r) => ({ ...r, total: Number(r.total), disposed: Number(r.disposed) })));
}));

async function claimTurnaround(req) {
  const { where, params } = docFilters(req);
  const [rows] = await pool.query(
    `SELECT DATE_FORMAT(d.created_at, '%Y-%m') AS month,
            ROUND(AVG(TIMESTAMPDIFF(HOUR, dwi.started_at, wa.decided_at)) / 24, 1) AS avg_days_to_first_decision
     FROM documents d
     JOIN document_workflow_instances dwi ON dwi.document_id = d.id
     JOIN workflow_approvals wa ON wa.instance_id = dwi.id AND wa.decision <> 'pending'
     ${where}
     GROUP BY month ORDER BY month`,
    params
  );
  return rows;
}

/** GET /api/reports/claim-turnaround — avg days from workflow start to a decision, by month registered. */
router.get('/claim-turnaround', asyncHandler(async (req, res) => ok(res, await claimTurnaround(req))));

/** GET /api/reports/audit-actions — action counts, for a quick activity chart. Needs the 'audit' module. */
router.get('/audit-actions', requireSection('audit-actions'), asyncHandler(async (req, res) => {
  const { where, params } = companyDateWhere(req);
  const [rows] = await pool.query(`SELECT action, COUNT(*) AS total FROM audit_log ${where} GROUP BY action ORDER BY total DESC`, params);
  return ok(res, rows);
}));

async function overdueCount(req) {
  const [[{ count }]] = await pool.query(
    `SELECT COUNT(*) AS count FROM documents d
     WHERE ${req.reportScope.sql} AND d.status = 'declared_final' AND d.retention_due_at IS NOT NULL AND d.retention_due_at < NOW()`,
    req.reportScope.params
  );
  return Number(count);
}

/**
 * GET /api/reports/overdue-retention — declared-final records past their
 * retention_due_at and not yet disposed. A records manager's "needs action"
 * number — deliberately unfiltered by the document filters, like /capacity.
 */
router.get('/overdue-retention', asyncHandler(async (req, res) => ok(res, { count: await overdueCount(req) })));

/** GET /api/reports/top-users — the 10 most active audit actors. Needs the 'audit' module. */
router.get('/top-users', requireSection('top-users'), asyncHandler(async (req, res) => {
  const { where, params } = companyDateWhere(req, 'created_at', 'a');
  const [rows] = await pool.query(
    `SELECT COALESCE(u.full_name, 'System') AS userName, COUNT(*) AS total
     FROM audit_log a LEFT JOIN users u ON u.id = a.user_id
     ${where} GROUP BY userName ORDER BY total DESC LIMIT 10`,
    params
  );
  return ok(res, rows);
}));

// ---------------------------------------------------------------------------
// Summary: KPIs, previous-period comparison and key findings
// ---------------------------------------------------------------------------

const DAY_MS = 24 * 60 * 60 * 1000;
const isoDate = (d) => d.toISOString().slice(0, 10);

/** The equal-length period immediately before [from, to], or null without a full range. */
function previousPeriod(query) {
  if (!query.from || !query.to) return null;
  const from = new Date(`${query.from}T00:00:00Z`);
  const to = new Date(`${query.to}T00:00:00Z`);
  if (Number.isNaN(from.getTime()) || Number.isNaN(to.getTime()) || to < from) return null;
  const days = Math.round((to - from) / DAY_MS) + 1;
  return { from: isoDate(new Date(from.getTime() - days * DAY_MS)), to: isoDate(new Date(from.getTime() - DAY_MS)), days };
}

async function periodKpis(req, query) {
  const { where, params } = docFilters(req, query);
  const [[row]] = await pool.query(
    `SELECT COUNT(*) AS records,
            SUM(d.status NOT IN ('archived','disposed')) AS live,
            SUM(d.status = 'pending_approval') AS pendingApproval,
            SUM(d.status IN ('approved','declared_final')) AS approved,
            SUM(d.status = 'rejected') AS rejected,
            SUM(d.status = 'disposed') AS disposed,
            SUM(d.retention_class_id IS NULL AND d.status NOT IN ('archived','disposed')) AS noRetention,
            SUM(d.department_id IS NULL) AS noDepartment,
            SUM(d.classification = 'confidential') AS confidential,
            COALESCE(SUM(v.page_count), 0) AS pages,
            COALESCE(SUM(v.size_bytes), 0) AS bytes
     FROM documents d LEFT JOIN document_versions v ON v.id = d.current_version_id ${where}`,
    params
  );
  const [[turn]] = await pool.query(
    `SELECT AVG(TIMESTAMPDIFF(HOUR, dwi.started_at, wa.decided_at)) AS hours
     FROM documents d
     JOIN document_workflow_instances dwi ON dwi.document_id = d.id
     JOIN workflow_approvals wa ON wa.instance_id = dwi.id AND wa.decision <> 'pending'
     ${where}`,
    params
  );
  const n = (v) => Number(v) || 0;
  return {
    records: n(row.records),
    live: n(row.live),
    pendingApproval: n(row.pendingApproval),
    approved: n(row.approved),
    rejected: n(row.rejected),
    disposed: n(row.disposed),
    noRetention: n(row.noRetention),
    noDepartment: n(row.noDepartment),
    confidential: n(row.confidential),
    pages: n(row.pages),
    bytes: n(row.bytes),
    avgDecisionHours: turn.hours === null ? null : Math.round(Number(turn.hours) * 10) / 10,
  };
}

const pct = (part, whole) => (whole ? Math.round((part / whole) * 1000) / 10 : 0);
function durationText(hours) {
  if (hours < 1) return 'under an hour';
  if (hours < 24) return `${hours} hours`;
  return `${Math.round((hours / 24) * 10) / 10} days`;
}

/** Plain-language observations about the filtered data, most important first. */
async function keyFindings(req, current, previous, period) {
  const findings = [];
  const add = (severity, text) => findings.push({ severity, text });
  const { where, params } = docFilters(req);

  if (!current.records) {
    add('info', 'No records match these filters.');
    return findings;
  }
  if (previous && period) {
    const delta = change(current.records, previous.records);
    if (delta === null) add('info', `${current.records} records in this ${period.days}-day period; none in the ${period.days} days before.`);
    else if (delta !== 0) add(delta > 0 ? 'positive' : 'warning', `Records captured ${delta > 0 ? 'up' : 'down'} ${Math.abs(delta)}% on the previous ${period.days} days (${previous.records} → ${current.records}).`);
  }

  const [types] = await pool.query(
    `SELECT dt.name, COUNT(*) AS total FROM documents d JOIN document_types dt ON dt.id = d.document_type_id ${where} GROUP BY dt.name ORDER BY total DESC LIMIT 1`,
    params
  );
  if (types.length) add('info', `${types[0].name} is the largest category — ${pct(Number(types[0].total), current.records)}% of records.`);

  const decisions = current.approved + current.rejected;
  if (decisions) add(current.rejected / decisions > 0.25 ? 'warning' : 'info', `${pct(current.approved, decisions)}% of decided records were approved (${current.approved} approved, ${current.rejected} rejected).`);

  if (current.avgDecisionHours !== null) {
    let text = `Average time to an approval decision: ${durationText(current.avgDecisionHours)}`;
    let severity = 'info';
    if (previous && previous.avgDecisionHours !== null && previous.avgDecisionHours > 0) {
      const delta = change(current.avgDecisionHours, previous.avgDecisionHours);
      if (delta) {
        text += `, ${delta > 0 ? 'slower' : 'faster'} than the previous period (${durationText(previous.avgDecisionHours)})`;
        severity = delta > 0 ? 'warning' : 'positive';
      }
    }
    add(severity, `${text}.`);
  }
  if (current.pendingApproval) add('warning', `${current.pendingApproval} record${current.pendingApproval === 1 ? ' is' : 's are'} still awaiting approval.`);
  if (current.live && current.noRetention) {
    add(pct(current.noRetention, current.live) > 20 ? 'warning' : 'info', `${pct(current.noRetention, current.live)}% of live records have no retention class, so they can't be scheduled for disposal.`);
  }
  if (current.noDepartment && pct(current.noDepartment, current.records) > 20) {
    add('info', `${pct(current.noDepartment, current.records)}% of records aren't linked to a department, which limits department reporting.`);
  }
  if (current.confidential) add('info', `${current.confidential} confidential record${current.confidential === 1 ? '' : 's'} (${pct(current.confidential, current.records)}%).`);

  const overdue = await overdueCount(req);
  if (overdue) add('critical', `${overdue} record${overdue === 1 ? ' is' : 's are'} overdue for disposal.`);

  const capture = companyDateWhere(req);
  const [sources] = await pool.query(
    `SELECT source, ROUND(AVG(success_rate), 1) AS rate, COUNT(*) AS batches FROM capture_batches ${capture.where} GROUP BY source HAVING rate < 90 ORDER BY rate LIMIT 1`,
    capture.params
  );
  if (sources.length) add('warning', `Capture via ${String(sources[0].source).replace(/_/g, ' ')} succeeds only ${sources[0].rate}% of the time (${sources[0].batches} batches).`);

  const rank = { critical: 0, warning: 1, positive: 2, info: 3 };
  return findings.sort((a, b) => rank[a.severity] - rank[b.severity]);
}

/**
 * GET /api/reports/summary — headline KPIs for the current filters, the same
 * KPIs for the equal-length period before (when a full date range is set),
 * plain-language key findings, and which sections this caller may see.
 */
router.get('/summary', asyncHandler(async (req, res) => {
  const period = previousPeriod(req.query);
  const [current, previous] = await Promise.all([
    periodKpis(req, req.query),
    period ? periodKpis(req, { ...req.query, from: period.from, to: period.to }) : null,
  ]);
  return ok(res, {
    current,
    previous,
    previousPeriod: period,
    findings: await keyFindings(req, current, previous, period),
    allowedSections: req.reportSections,
  });
}));

// ---------------------------------------------------------------------------
// Export
// ---------------------------------------------------------------------------

/**
 * Runs only the requested sections (default: all the caller may see), with
 * the same filters and scope as the on-screen cards, so an export can never
 * drift from what "Reports" shows or include what the caller can't see.
 */
async function buildReportSections(req, sectionKeys) {
  const want = (key) => sectionKeys.includes(key);
  const { where, params } = docFilters(req);
  const dated = companyDateWhere(req);
  const sections = [];

  if (want('by-status')) {
    const [rows] = await pool.query(`SELECT d.status, COUNT(*) AS total FROM documents d ${where} GROUP BY d.status`, params);
    sections.push({ name: 'Records by status', title: 'Records by status', headers: ['status', 'total'], rows });
  }
  if (want('by-department')) {
    const [rows] = await pool.query(
      `SELECT dep.name AS department, COUNT(*) AS total FROM documents d LEFT JOIN departments dep ON dep.id = d.department_id ${where} GROUP BY dep.name ORDER BY total DESC`,
      params
    );
    sections.push({ name: 'Records by department', title: 'Records by department', headers: ['department', 'total'], rows });
  }
  if (want('by-category')) {
    const [rows] = await pool.query(
      `SELECT dt.name AS category, COUNT(*) AS total, COALESCE(SUM(v.size_bytes), 0) AS totalBytes
       FROM documents d JOIN document_types dt ON dt.id = d.document_type_id LEFT JOIN document_versions v ON v.id = d.current_version_id
       ${where} GROUP BY dt.name ORDER BY total DESC`,
      params
    );
    sections.push({ name: 'Records by category', title: 'Records by category', headers: ['category', 'total', 'totalBytes'], rows });
  }
  if (want('by-folder')) {
    const [rows] = await pool.query(
      `SELECT f.path AS folder, COUNT(*) AS total, COALESCE(SUM(v.size_bytes), 0) AS totalBytes
       FROM documents d JOIN folders f ON f.id = d.folder_id LEFT JOIN document_versions v ON v.id = d.current_version_id
       ${where} GROUP BY f.path ORDER BY total DESC LIMIT 15`,
      params
    );
    sections.push({ name: 'Records by folder', title: 'Records by folder (top 15)', headers: ['folder', 'total', 'totalBytes'], rows });
  }
  if (want('by-classification')) {
    const [rows] = await pool.query(`SELECT d.classification, COUNT(*) AS total FROM documents d ${where} GROUP BY d.classification ORDER BY total DESC`, params);
    sections.push({ name: 'Records by classification', title: 'Records by classification', headers: ['classification', 'total'], rows });
  }
  if (want('capacity')) {
    sections.push({ name: 'Storage capacity', title: 'Storage capacity', headers: ['usedBytes', 'objectCount', 'documentCount', 'capacityBytes'], rows: [await capacityFor(req)] });
  }
  if (want('captured-over-time')) {
    const [rows] = await pool.query(`SELECT DATE_FORMAT(d.created_at, '%Y-%m') AS month, COUNT(*) AS total FROM documents d ${where} GROUP BY month ORDER BY month`, params);
    sections.push({ name: 'Captured over time', title: 'Records captured over time', headers: ['month', 'total'], rows });
  }
  if (want('capture-by-source')) {
    const [rows] = await pool.query(
      `SELECT source, COUNT(*) AS total, ROUND(AVG(success_rate), 1) AS avgSuccessRate FROM capture_batches ${dated.where} GROUP BY source ORDER BY total DESC`,
      dated.params
    );
    sections.push({ name: 'Capture by source', title: 'Capture success by source', headers: ['source', 'total', 'avgSuccessRate'], rows });
  }
  if (want('claim-turnaround')) {
    const rows = (await claimTurnaround(req)).map((r) => ({ month: r.month, avgDaysToFirstDecision: r.avg_days_to_first_decision }));
    sections.push({ name: 'Claim turnaround', title: 'Claim turnaround (avg days)', headers: ['month', 'avgDaysToFirstDecision'], rows });
  }
  if (want('retention-status')) {
    const [rows] = await pool.query(
      `SELECT COALESCE(rc.name, 'No retention class') AS retentionClass, COUNT(*) AS total, SUM(d.status = 'disposed') AS disposed
       FROM documents d LEFT JOIN retention_classes rc ON rc.id = d.retention_class_id ${where} GROUP BY rc.name ORDER BY total DESC`,
      params
    );
    sections.push({ name: 'Retention status', title: 'Retention & disposal status', headers: ['retentionClass', 'total', 'disposed'], rows });
  }
  if (want('overdue-retention')) {
    sections.push({ name: 'Overdue retention', title: 'Overdue for disposal', headers: ['count'], rows: [{ count: await overdueCount(req) }] });
  }
  if (want('audit-actions')) {
    const [rows] = await pool.query(`SELECT action, COUNT(*) AS total FROM audit_log ${dated.where} GROUP BY action ORDER BY total DESC`, dated.params);
    sections.push({ name: 'Audit actions', title: 'Audit actions breakdown', headers: ['action', 'total'], rows });
  }
  if (want('top-users')) {
    const actors = companyDateWhere(req, 'created_at', 'a');
    const [rows] = await pool.query(
      `SELECT COALESCE(u.full_name, 'System') AS userName, COUNT(*) AS total FROM audit_log a LEFT JOIN users u ON u.id = a.user_id
       ${actors.where} GROUP BY userName ORDER BY total DESC LIMIT 10`,
      actors.params
    );
    sections.push({ name: 'Top audit actors', title: 'Top audit actors', headers: ['userName', 'total'], rows });
  }
  return sections;
}

/** The key findings as an export section, so a report says what the numbers mean, not just the numbers. */
async function findingsSection(req) {
  const period = previousPeriod(req.query);
  const current = await periodKpis(req, req.query);
  const previous = period ? await periodKpis(req, { ...req.query, from: period.from, to: period.to }) : null;
  const findings = await keyFindings(req, current, previous, period);
  return {
    name: 'Key findings',
    title: 'Key findings',
    headers: ['severity', 'finding'],
    rows: findings.map((f) => ({ severity: f.severity, finding: f.text })),
  };
}

/**
 * GET /api/reports/export?format=csv|xlsx|pdf&sections=key,key&includeSignature=true
 * `sections`: comma-separated keys from REPORT_SECTION_KEYS — the same set
 * the on-screen "Customize" picker offers; keys the caller may not see are
 * dropped, and an empty list falls back to every section they may see.
 * Key findings are always included first.
 * `includeSignature`: PDF only — appends the requesting user's saved
 * signature (Settings -> My Signature) as an attestation page.
 */
router.get('/export', asyncHandler(async (req, res) => {
  const format = ['csv', 'xlsx', 'pdf'].includes(req.query.format) ? req.query.format : 'csv';
  const requestedKeys = req.query.sections
    ? String(req.query.sections).split(',').map((s) => s.trim()).filter((s) => req.reportSections.includes(s))
    : [];
  const sections = [
    await findingsSection(req),
    ...await buildReportSections(req, requestedKeys.length ? requestedKeys : req.reportSections),
  ];
  const { branding, logo } = await getHomeBrandingWithLogo();

  await logAudit({ userId: req.user.id, action: 'Download', recordType: 'report', recordId: 'export', detail: `format=${format}`, ip: req.ip });

  if (format === 'xlsx') {
    res.setHeader('Content-Type', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
    res.setHeader('Content-Disposition', 'attachment; filename="reports-export.xlsx"');
    return res.send(toXlsxBuffer(sections, { companyName: branding?.name }));
  }
  if (format === 'pdf') {
    let signature = null;
    if (req.query.includeSignature === 'true') {
      const sig = await signatureService.getSignatureImage(req.user.id);
      if (sig) signature = { ...sig, signedBy: req.user.fullName };
    }
    const kpi = await periodKpis(req, req.query);
    const fmt = (n) => Number(n || 0).toLocaleString('en-GB');
    const { formatBytes } = require('../utils/pdfReport'); // eslint-disable-line global-require
    const period = req.query.from && req.query.to ? `${req.query.from} to ${req.query.to}` : 'All time';
    const filters = [
      period,
      req.query.departmentId ? 'one department' : null,
      req.query.documentTypeId ? 'one document type' : null,
    ].filter(Boolean).join('  ·  ');
    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="records-report-${new Date().toISOString().slice(0, 10)}.pdf"`);
    return res.send(await toPdfBuffer('Records Management Report', sections, {
      branding, logo, signature,
      subtitle: filters,
      generatedBy: req.user.fullName,
      classification: 'Internal — confidential',
      summary: [
        { label: 'Records', value: fmt(kpi.records) },
        { label: 'Live records', value: fmt(kpi.live) },
        { label: 'Awaiting approval', value: fmt(kpi.pendingApproval), tone: kpi.pendingApproval ? 'warning' : 'good' },
        { label: 'Approved', value: fmt(kpi.approved), tone: 'good' },
        { label: 'Without retention class', value: fmt(kpi.noRetention), tone: kpi.noRetention ? 'warning' : 'good' },
        { label: 'Confidential', value: fmt(kpi.confidential) },
        { label: 'Pages held', value: fmt(kpi.pages) },
        { label: 'Storage used', value: formatBytes(kpi.bytes) },
      ],
    }));
  }
  // csv: one section per block, separated by a blank line and its own header row — a single flat CSV can't represent multiple differently-shaped tables otherwise.
  const header = branding?.name ? `${branding.name} — Reports Export — Generated ${new Date().toISOString()}\n\n` : '';
  const csv = header + sections.map((s) => `${s.name}\n${toCsv(s.headers, s.rows)}`).join('\n\n');
  res.setHeader('Content-Type', 'text/csv');
  res.setHeader('Content-Disposition', 'attachment; filename="reports-export.csv"');
  return res.send(csv);
}));

module.exports = router;
module.exports.REPORT_SECTIONS = REPORT_SECTIONS;
module.exports.REPORT_SECTION_KEYS = REPORT_SECTION_KEYS;
