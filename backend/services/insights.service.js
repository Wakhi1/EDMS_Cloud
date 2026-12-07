/**
 * services/insights.service.js
 * Everything behind the Dashboard's insight sections (GET
 * /api/dashboard/insights): headline KPIs with period-over-period change, a
 * ranked "needs attention" queue, a 12-month activity trend, workflow
 * performance, governance health, the caller's own work, and team activity.
 *
 * RBAC, applied in three layers:
 *   1. Company — every query is scoped to the caller's company_id.
 *   2. Module — each section is computed only when the caller's role can
 *      view the module it's about (role_module_permissions); otherwise it
 *      is null and listed as false in `access`, and the client hides it.
 *   3. Record — document counts only include records this user may open
 *      (acl.service.js#accessibleDocumentIds), so a dashboard can never
 *      reveal the existence of restricted records.
 */
const { pool } = require('../config/db');
const { accessibleDocumentIds } = require('./acl.service');

const DAY = 24 * 60 * 60 * 1000;
const STALE_DRAFT_DAYS = 14;
const STALLED_STEP_DAYS = 7;

async function viewableModules(user) {
  if (user.role === 'System Administrator') return null; // everything
  const [rows] = await pool.query(
    'SELECT module FROM role_module_permissions WHERE company_id = ? AND role_id = ? AND can_view = 1',
    [user.companyId, user.roleId]
  );
  return new Set(rows.map((r) => r.module));
}

/**
 * `d.company_id = ? [AND d.id IN (…)]` for this user — the shared
 * document scope every query below starts from. An empty accessible set
 * becomes `AND 1 = 0` rather than an invalid `IN ()`.
 */
function docScope(user, accessible, alias = 'd') {
  if (accessible === null) return { sql: `${alias}.company_id = ?`, params: [user.companyId] };
  if (!accessible.size) return { sql: '1 = 0', params: [] };
  return { sql: `${alias}.company_id = ? AND ${alias}.id IN (?)`, params: [user.companyId, [...accessible]] };
}

const num = (v) => Number(v) || 0;
/** Percentage change, or null when there's no base to compare against. */
const change = (current, previous) => (previous ? Math.round(((current - previous) / previous) * 1000) / 10 : null);
const plural = (n, word) => `${n} ${word}${n === 1 ? '' : 's'}`;

function monthKeys(count) {
  const keys = [];
  const d = new Date();
  d.setDate(1);
  for (let i = count - 1; i >= 0; i -= 1) {
    const m = new Date(d.getFullYear(), d.getMonth() - i, 1);
    keys.push(`${m.getFullYear()}-${String(m.getMonth() + 1).padStart(2, '0')}`);
  }
  return keys;
}

async function kpis(user, scope) {
  const [[row]] = await pool.query(
    `SELECT COUNT(*) AS total,
            SUM(d.status NOT IN ('archived','disposed')) AS live,
            SUM(d.created_at >= NOW() - INTERVAL 30 DAY) AS last30,
            SUM(d.created_at >= NOW() - INTERVAL 60 DAY AND d.created_at < NOW() - INTERVAL 30 DAY) AS prev30,
            SUM(d.status = 'pending_approval') AS pending,
            SUM(d.status = 'declared_final') AS finalised,
            MAX(d.created_at) AS lastCapturedAt,
            COALESCE(SUM(CASE WHEN d.status NOT IN ('archived','disposed') THEN v.page_count END), 0) AS pages,
            COALESCE(SUM(CASE WHEN d.status NOT IN ('archived','disposed') THEN v.size_bytes END), 0) AS bytes
     FROM documents d LEFT JOIN document_versions v ON v.id = d.current_version_id
     WHERE ${scope.sql} AND (v.file_name IS NULL OR v.file_name NOT LIKE '.%')`,
    scope.params
  );
  return {
    totalRecords: num(row.total),
    liveRecords: num(row.live),
    capturedLast30: num(row.last30),
    capturedPrev30: num(row.prev30),
    capturedChangePct: change(num(row.last30), num(row.prev30)),
    pendingApproval: num(row.pending),
    declaredFinal: num(row.finalised),
    pages: num(row.pages),
    bytes: num(row.bytes),
    lastCapturedAt: row.lastCapturedAt,
    daysSinceLastCapture: row.lastCapturedAt ? Math.floor((Date.now() - new Date(row.lastCapturedAt).getTime()) / DAY) : null,
  };
}

async function activityTrend(user, scope, can) {
  const keys = monthKeys(12);
  const [captured] = await pool.query(
    `SELECT DATE_FORMAT(d.created_at, '%Y-%m') AS month, COUNT(*) AS total
     FROM documents d WHERE ${scope.sql} AND d.created_at >= ? GROUP BY month`,
    [...scope.params, `${keys[0]}-01`]
  );
  const byMonth = new Map(captured.map((r) => [r.month, num(r.total)]));

  let decided = null;
  if (can('approvals', 'workflow', 'reports')) {
    const [rows] = await pool.query(
      `SELECT DATE_FORMAT(wa.decided_at, '%Y-%m') AS month, SUM(wa.decision = 'approved') AS approved, SUM(wa.decision = 'rejected') AS rejected
       FROM workflow_approvals wa WHERE wa.company_id = ? AND wa.decision <> 'pending' AND wa.decided_at >= ? GROUP BY month`,
      [user.companyId, `${keys[0]}-01`]
    );
    decided = new Map(rows.map((r) => [r.month, { approved: num(r.approved), rejected: num(r.rejected) }]));
  }
  return keys.map((month) => ({
    month,
    captured: byMonth.get(month) || 0,
    approved: decided ? (decided.get(month)?.approved || 0) : null,
    rejected: decided ? (decided.get(month)?.rejected || 0) : null,
  }));
}

async function workflowPerformance(user) {
  const [[decisions]] = await pool.query(
    `SELECT SUM(decision = 'approved') AS approved, SUM(decision = 'rejected') AS rejected,
            AVG(CASE WHEN decided_at >= NOW() - INTERVAL 90 DAY THEN TIMESTAMPDIFF(HOUR, created_at, decided_at) END) AS avgHours90,
            AVG(CASE WHEN decided_at < NOW() - INTERVAL 90 DAY AND decided_at >= NOW() - INTERVAL 180 DAY THEN TIMESTAMPDIFF(HOUR, created_at, decided_at) END) AS avgHoursPrev90,
            AVG(TIMESTAMPDIFF(HOUR, created_at, decided_at)) AS avgHoursAll
     FROM workflow_approvals WHERE company_id = ? AND decision <> 'pending'`,
    [user.companyId]
  );
  const [[instances]] = await pool.query(
    `SELECT SUM(status = 'in_progress') AS active, SUM(status = 'approved') AS approved, SUM(status = 'rejected') AS rejected
     FROM document_workflow_instances WHERE company_id = ?`,
    [user.companyId]
  );
  // Where work is waiting: pending steps grouped by step, with age and SLA breaches.
  const [steps] = await pool.query(
    `SELECT ws.step_name AS step, w.name AS workflow, COUNT(*) AS pending,
            ROUND(AVG(TIMESTAMPDIFF(HOUR, wa.created_at, NOW())) / 24, 1) AS avgAgeDays,
            MAX(TIMESTAMPDIFF(DAY, wa.created_at, NOW())) AS oldestDays,
            SUM(ws.sla_days IS NOT NULL AND TIMESTAMPDIFF(DAY, wa.created_at, NOW()) > ws.sla_days) AS overSla
     FROM workflow_approvals wa
     JOIN workflow_steps ws ON ws.id = wa.step_id
     JOIN workflows w ON w.id = ws.workflow_id
     WHERE wa.company_id = ? AND wa.decision = 'pending'
     GROUP BY ws.id ORDER BY pending DESC, oldestDays DESC LIMIT 5`,
    [user.companyId]
  );
  const approved = num(decisions.approved);
  const rejected = num(decisions.rejected);
  const hours = (h) => (h === null || h === undefined ? null : Math.round(Number(h) * 10) / 10);
  const avg90 = hours(decisions.avgHours90);
  return {
    decisions: approved + rejected,
    approved,
    rejected,
    approvalRatePct: approved + rejected ? Math.round((approved / (approved + rejected)) * 1000) / 10 : null,
    // Hours, not days: most decisions here take less than a day, which "0 days" would hide.
    avgDecisionHours: avg90 ?? hours(decisions.avgHoursAll),
    avgDecisionHoursPrev: hours(decisions.avgHoursPrev90),
    turnaroundWindow: avg90 !== null ? 'last 90 days' : 'all time',
    activeWorkflows: num(instances.active),
    completedWorkflows: num(instances.approved) + num(instances.rejected),
    bottlenecks: steps.map((s) => ({
      step: s.step,
      workflow: s.workflow,
      pending: num(s.pending),
      avgAgeDays: Number(s.avgAgeDays) || 0,
      oldestDays: num(s.oldestDays),
      overSla: num(s.overSla),
    })),
  };
}

async function governance(user, scope) {
  const [[row]] = await pool.query(
    `SELECT COUNT(*) AS live,
            SUM(d.retention_class_id IS NOT NULL) AS withRetention,
            SUM(d.department_id IS NOT NULL) AS withDepartment,
            SUM(d.member_number IS NOT NULL AND d.member_number <> '') AS withMember,
            SUM(d.classification <> 'internal') AS explicitlyClassified,
            SUM(v.ocr_text IS NOT NULL AND v.ocr_text <> '') AS searchable,
            SUM(d.status = 'draft' AND d.created_at < NOW() - INTERVAL ${STALE_DRAFT_DAYS} DAY) AS staleDrafts
     FROM documents d LEFT JOIN document_versions v ON v.id = d.current_version_id
     WHERE ${scope.sql} AND d.status NOT IN ('archived','disposed') AND (v.file_name IS NULL OR v.file_name NOT LIKE '.%')`,
    scope.params
  );
  const [[retention]] = await pool.query(
    `SELECT SUM(d.status = 'declared_final' AND d.retention_due_at < NOW()) AS overdue,
            SUM(d.status = 'declared_final' AND d.retention_due_at >= NOW() AND d.retention_due_at < NOW() + INTERVAL 30 DAY) AS dueSoon
     FROM documents d WHERE ${scope.sql}`,
    scope.params
  );
  const live = num(row.live);
  const pct = (n) => (live ? Math.round((num(n) / live) * 1000) / 10 : null);
  const coverage = [
    { key: 'retention', label: 'Retention class assigned', pct: pct(row.withRetention), count: num(row.withRetention) },
    { key: 'searchable', label: 'Text searchable (OCR / text layer)', pct: pct(row.searchable), count: num(row.searchable) },
    { key: 'department', label: 'Department recorded', pct: pct(row.withDepartment), count: num(row.withDepartment) },
    { key: 'member', label: 'Member number captured', pct: pct(row.withMember), count: num(row.withMember) },
  ];
  const scored = coverage.filter((c) => c.pct !== null);
  return {
    liveRecords: live,
    healthScore: scored.length ? Math.round(scored.reduce((s, c) => s + c.pct, 0) / scored.length) : null,
    coverage,
    staleDrafts: num(row.staleDrafts),
    overdueDisposal: num(retention.overdue),
    dueForDisposal30: num(retention.dueSoon),
  };
}

async function myWork(user, scope) {
  const [[mine]] = await pool.query(
    `SELECT SUM(d.status = 'draft') AS drafts, SUM(d.status = 'pending_approval') AS inApproval,
            SUM(d.status = 'rejected') AS rejected, SUM(d.created_at >= NOW() - INTERVAL 30 DAY) AS added30
     FROM documents d WHERE ${scope.sql} AND d.created_by = ?`,
    [...scope.params, user.id]
  );
  const [[inbox]] = await pool.query(
    // Same rule as the Approvals inbox (approvals.routes.js GET /), so the two always agree.
    `SELECT COUNT(*) AS pending, MAX(TIMESTAMPDIFF(DAY, wa.created_at, NOW())) AS oldestDays
     FROM workflow_approvals wa
     WHERE wa.company_id = ? AND wa.decision = 'pending' AND wa.approver_id = ?`,
    [user.companyId, user.id]
  );
  const [recent] = await pool.query(
    `SELECT d.id, d.record_no AS recordNo, d.title, d.status, d.updated_at AS updatedAt
     FROM documents d WHERE ${scope.sql} AND (d.created_by = ? OR d.owner_id = ?)
     ORDER BY d.updated_at DESC LIMIT 5`,
    [...scope.params, user.id, user.id]
  );
  return {
    drafts: num(mine.drafts),
    inApproval: num(mine.inApproval),
    rejected: num(mine.rejected),
    added30: num(mine.added30),
    approvalsWaiting: num(inbox.pending),
    oldestApprovalDays: inbox.oldestDays === null ? null : num(inbox.oldestDays),
    recent,
  };
}

async function teamActivity(user) {
  const [rows] = await pool.query(
    `SELECT u.id, u.full_name AS name, r.name AS role, COUNT(*) AS actions,
            SUM(a.action IN ('Create','Upload','Capture')) AS created,
            SUM(a.action IN ('Approve','Reject')) AS decisions,
            MAX(a.created_at) AS lastActiveAt
     FROM audit_log a JOIN users u ON u.id = a.user_id LEFT JOIN roles r ON r.id = u.role_id
     WHERE a.company_id = ? AND a.created_at >= NOW() - INTERVAL 30 DAY
     GROUP BY u.id ORDER BY actions DESC LIMIT 6`,
    [user.companyId]
  );
  const [[security]] = await pool.query(
    `SELECT (SELECT COUNT(*) FROM audit_log WHERE company_id = ? AND action = 'Permission' AND detail LIKE 'Denied%' AND created_at >= NOW() - INTERVAL 7 DAY) AS denials7,
            (SELECT COUNT(*) FROM users WHERE company_id = ? AND is_locked = 1) AS lockedAccounts,
            (SELECT COUNT(DISTINCT user_id) FROM audit_log WHERE company_id = ? AND action = 'Login' AND created_at >= NOW() - INTERVAL 30 DAY) AS activeUsers30,
            (SELECT COUNT(*) FROM users WHERE company_id = ? AND is_active = 1) AS activeAccounts`,
    [user.companyId, user.companyId, user.companyId, user.companyId]
  );
  return {
    topUsers: rows.map((r) => ({ ...r, actions: num(r.actions), created: num(r.created), decisions: num(r.decisions) })),
    accessDenials7: num(security.denials7),
    lockedAccounts: num(security.lockedAccounts),
    activeUsers30: num(security.activeUsers30),
    activeAccounts: num(security.activeAccounts),
  };
}

async function captureHealth(user) {
  const [[items]] = await pool.query(
    `SELECT SUM(status = 'failed') AS failed, SUM(status = 'duplicate') AS duplicates, COUNT(*) AS total
     FROM capture_batch_items WHERE company_id = ? AND created_at >= NOW() - INTERVAL 30 DAY`,
    [user.companyId]
  );
  const [connectors] = await pool.query(
    `SELECT id, name, status FROM integrations WHERE company_id = ? AND id IN ('watched_folder','ftp','email_intake')
       AND JSON_EXTRACT(config_json, '$.enabled') = true`,
    [user.companyId]
  );
  return {
    items30: num(items.total),
    failed30: num(items.failed),
    duplicates30: num(items.duplicates),
    connectorsInError: connectors.filter((c) => c.status === 'error').map((c) => c.name),
  };
}

/**
 * Turns the computed sections into a short, ranked list of things worth
 * acting on — each with a severity, a one-line explanation and where to go.
 */
function buildAttention({ my, workflow, gov, capture, team, kpi }) {
  const items = [];
  const add = (severity, title, detail, route) => items.push({ severity, title, detail, route });

  if (my && my.approvalsWaiting) {
    add(my.oldestApprovalDays > STALLED_STEP_DAYS ? 'critical' : 'warning', `${plural(my.approvalsWaiting, 'approval')} waiting on you`,
      my.oldestApprovalDays ? `Oldest has waited ${plural(my.oldestApprovalDays, 'day')}` : 'Arrived today', '/approvals');
  }
  if (my && my.rejected) add('warning', `${plural(my.rejected, 'record')} of yours rejected`, 'Review the comments and resubmit', '/repository?status=rejected');
  if (workflow) {
    const overSla = workflow.bottlenecks.reduce((s, b) => s + b.overSla, 0);
    if (overSla) add('critical', `${plural(overSla, 'approval')} past SLA`, `Slowest step: ${workflow.bottlenecks[0].step} (${workflow.bottlenecks[0].workflow})`, '/approvals');
    const stalled = workflow.bottlenecks.filter((b) => b.oldestDays > STALLED_STEP_DAYS);
    if (!overSla && stalled.length) {
      add('warning', `Approvals stalled at "${stalled[0].step}"`, `${plural(stalled[0].pending, 'item')}, oldest ${plural(stalled[0].oldestDays, 'day')}`, '/approvals');
    }
  }
  if (gov) {
    if (gov.overdueDisposal) add('critical', `${plural(gov.overdueDisposal, 'record')} overdue for disposal`, 'Retention period has ended — dispose or extend', '/retention');
    if (gov.dueForDisposal30) add('info', `${plural(gov.dueForDisposal30, 'record')} due for disposal within 30 days`, 'Plan the disposal review', '/retention');
    const retention = gov.coverage.find((c) => c.key === 'retention');
    if (retention && retention.pct !== null && retention.pct < 80 && gov.liveRecords) {
      add('warning', `${plural(gov.liveRecords - retention.count, 'record')} without a retention class`, `${retention.pct}% coverage — these will never be scheduled for disposal`, '/repository?retention=none');
    }
    if (gov.staleDrafts) add('info', `${plural(gov.staleDrafts, 'draft')} untouched for ${STALE_DRAFT_DAYS}+ days`, 'Finalise, route for approval or remove', '/repository?status=draft');
  }
  if (capture) {
    if (capture.connectorsInError.length) add('critical', `Capture connector error: ${capture.connectorsInError.join(', ')}`, 'Automated intake has stopped — check Integrations', '/integrations');
    if (capture.failed30) add('warning', `${plural(capture.failed30, 'captured file')} failed in the last 30 days`, `${capture.items30} files processed in total`, '/capture');
  }
  if (team) {
    if (team.lockedAccounts) add('warning', `${plural(team.lockedAccounts, 'account')} locked`, 'Repeated failed sign-ins — verify and unlock', '/people');
    if (team.accessDenials7 >= 5) add('info', `${team.accessDenials7} access denials this week`, 'Users may need their roles reviewed', '/audit');
  }
  if (kpi && kpi.daysSinceLastCapture !== null && kpi.daysSinceLastCapture > 30) {
    add('info', `No new records for ${kpi.daysSinceLastCapture} days`, 'Check that capture and upload channels are in use', '/capture');
  }

  const rank = { critical: 0, warning: 1, info: 2 };
  return items.sort((a, b) => rank[a.severity] - rank[b.severity]);
}

async function buildInsights(user) {
  const modules = await viewableModules(user);
  const can = (...names) => modules === null || names.some((n) => modules.has(n));
  const access = {
    records: can('repository'),
    workflow: can('approvals', 'workflow', 'reports'),
    governance: can('retention', 'reports'),
    capture: can('capture', 'integrations'),
    team: can('audit', 'users'),
  };

  const accessible = access.records ? await accessibleDocumentIds(user) : null;
  const scope = docScope(user, accessible);

  const [kpi, trend, workflow, gov, my, team, capture] = await Promise.all([
    access.records ? kpis(user, scope) : null,
    access.records ? activityTrend(user, scope, can) : null,
    access.workflow ? workflowPerformance(user) : null,
    access.governance && access.records ? governance(user, scope) : null,
    myWork(user, access.records ? scope : { sql: '1 = 0', params: [] }),
    access.team ? teamActivity(user) : null,
    access.capture ? captureHealth(user) : null,
  ]);

  return {
    generatedAt: new Date().toISOString(),
    access,
    kpis: kpi,
    trend,
    workflow,
    governance: gov,
    myWork: my,
    team,
    capture,
    attention: buildAttention({ my, workflow, gov, capture, team, kpi }),
  };
}

module.exports = { buildInsights, viewableModules, docScope, change };
