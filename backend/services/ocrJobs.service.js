/**
 * services/ocrJobs.service.js
 * Background OCR: one job per record version (ocr_jobs table), run outside
 * the request so big scans never hold up an upload or time out. Jobs come
 * from uploads (when "OCR at upload" is on) and from Repository → Run OCR.
 *
 * The queue lives in the database, so it survives a restart: jobs left
 * "running" by a stopped server are put back in the queue at start-up.
 * Only the scheduler worker runs jobs (startOcrWorker, from server.js);
 * any worker may enqueue, and the runner polls for new work.
 *
 * Progress (pages done / total) is written as pages finish, at most about
 * once a second, and read by GET /api/ocr/jobs.
 */
const { pool } = require('../config/db');
const logger = require('../config/logger');
const { logAudit } = require('./audit.service');
const { ocrForJob } = require('./ocr.service');
const { loadVersionPlaintext } = require('./document.service');
const { getSettingBool } = require('./settings.service');

const POLL_MS = 3000;
const ACTIVE = ['queued', 'running'];

function concurrency() {
  const n = Number.parseInt(process.env.OCR_JOB_CONCURRENCY, 10);
  return Number.isInteger(n) && n > 0 ? Math.min(n, 4) : 1;
}

let running = 0;
let timer = null;
let started = false;

/**
 * Queues OCR for each record's current version. A record that already has
 * a queued or running job keeps it (its id is returned). Returns the job
 * ids and the records skipped (not found / another company).
 */
async function enqueue({ companyId, documentIds, userId, source = 'manual', force = false }) {
  const ids = [...new Set((documentIds || []).map(Number).filter(Number.isInteger))];
  if (!ids.length) return { jobs: [], skipped: [] };
  const [docs] = await pool.query(
    'SELECT id, current_version_id FROM documents WHERE company_id = ? AND id IN (?) AND current_version_id IS NOT NULL',
    [companyId, ids]
  );
  const found = new Set(docs.map((d) => d.id));
  const jobs = [];
  for (const d of docs) {
    // eslint-disable-next-line no-await-in-loop
    const [[active]] = await pool.query(
      'SELECT id FROM ocr_jobs WHERE document_id = ? AND version_id = ? AND status IN (?) ORDER BY id DESC LIMIT 1',
      [d.id, d.current_version_id, ACTIVE]
    );
    if (active) { jobs.push(active.id); continue; } // eslint-disable-line no-continue
    // eslint-disable-next-line no-await-in-loop
    const [r] = await pool.query(
      `INSERT INTO ocr_jobs (company_id, document_id, version_id, source, force_ocr, requested_by)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [companyId, d.id, d.current_version_id, source, force ? 1 : 0, userId || null]
    );
    jobs.push(r.insertId);
  }
  kick();
  return { jobs, skipped: ids.filter((id) => !found.has(id)) };
}

/** Queues upload OCR for a freshly registered record when the setting is on. Never throws. */
async function enqueueAfterUpload({ companyId, documentId, userId }) {
  try {
    if (!await getSettingBool('ocr_on_upload', true)) return null;
    const { jobs } = await enqueue({ companyId, documentIds: [documentId], userId, source: 'upload' });
    return jobs[0] || null;
  } catch (err) {
    logger.error('Could not queue OCR after upload', { documentId, error: err.message });
    return null;
  }
}

/** Job rows (company-scoped) by job ids and/or document ids — the latest per document for documentIds. */
async function status(companyId, { jobIds = [], documentIds = [] } = {}) {
  const clauses = [];
  const params = [companyId];
  if (jobIds.length) { clauses.push('j.id IN (?)'); params.push(jobIds); }
  if (documentIds.length) {
    clauses.push('j.id IN (SELECT MAX(id) FROM ocr_jobs WHERE company_id = ? AND document_id IN (?) GROUP BY document_id)');
    params.push(companyId, documentIds);
  }
  if (!clauses.length) return [];
  const [rows] = await pool.query(
    `SELECT j.id, j.document_id, j.version_id, j.status, j.source, j.pages_total, j.pages_done, j.progress, j.chars_found,
            j.error, j.created_at, j.started_at, j.finished_at,
            d.record_no, d.title,
            (SELECT COUNT(*) FROM ocr_jobs q WHERE q.status = 'queued' AND q.id < j.id) AS queue_position
       FROM ocr_jobs j JOIN documents d ON d.id = j.document_id
      WHERE j.company_id = ? AND (${clauses.join(' OR ')})
      ORDER BY j.id`,
    params
  );
  return rows;
}

/** The company's queued/running jobs plus those finished in the last hour. */
async function recent(companyId) {
  const [rows] = await pool.query(
    `SELECT id FROM ocr_jobs WHERE company_id = ?
        AND (status IN (?) OR finished_at > NOW() - INTERVAL 1 HOUR)
      ORDER BY id DESC LIMIT 200`,
    [companyId, ACTIVE]
  );
  return rows.length ? status(companyId, { jobIds: rows.map((r) => r.id) }) : [];
}

async function cancel(companyId, jobId) {
  const [r] = await pool.query(
    "UPDATE ocr_jobs SET status = 'cancelled', finished_at = NOW() WHERE id = ? AND company_id = ? AND status = 'queued'",
    [jobId, companyId]
  );
  return r.affectedRows === 1;
}

// ── Runner ───────────────────────────────────────────────────────────

async function claimNext() {
  for (let attempt = 0; attempt < 5; attempt += 1) {
    // eslint-disable-next-line no-await-in-loop
    const [[next]] = await pool.query("SELECT id FROM ocr_jobs WHERE status = 'queued' ORDER BY id LIMIT 1");
    if (!next) return null;
    // eslint-disable-next-line no-await-in-loop
    const [r] = await pool.query("UPDATE ocr_jobs SET status = 'running', started_at = NOW() WHERE id = ? AND status = 'queued'", [next.id]);
    if (r.affectedRows === 1) {
      // eslint-disable-next-line no-await-in-loop
      const [[job]] = await pool.query('SELECT * FROM ocr_jobs WHERE id = ?', [next.id]);
      return job;
    }
  }
  return null;
}

async function runJob(job) {
  let lastWrite = 0;
  const onProgress = async ({ pagesDone, pagesTotal }) => {
    const now = Date.now();
    if (pagesDone < pagesTotal && now - lastWrite < 1000) return;
    lastWrite = now;
    const progress = pagesTotal ? Math.min(99, Math.round((pagesDone / pagesTotal) * 100)) : 0;
    await pool.query('UPDATE ocr_jobs SET pages_done = ?, pages_total = ?, progress = ? WHERE id = ?', [pagesDone, pagesTotal, progress, job.id]);
  };
  try {
    const file = await loadVersionPlaintext(job.version_id);
    if (!file) throw new Error('The record version no longer exists');
    const result = await ocrForJob(file.buffer, file.mimeType, file.fileName, { onProgress, force: Boolean(job.force_ocr) });
    await pool.query('UPDATE document_versions SET ocr_text = ? WHERE id = ?', [result.text, job.version_id]);
    await pool.query(
      "UPDATE ocr_jobs SET status = 'done', progress = 100, pages_done = COALESCE(pages_total, pages_done), chars_found = ?, error = NULL, finished_at = NOW() WHERE id = ?",
      [result.text ? result.text.length : 0, job.id]
    );
    if (job.source === 'manual') {
      await logAudit({
        userId: job.requested_by, action: 'Edit', recordType: 'document', recordId: job.document_id,
        detail: `OCR run: ${result.text ? `${result.text.length} characters of text` : 'no text found'} (${result.pagesTotal} page(s))`,
      });
    }
  } catch (err) {
    logger.warn('OCR job failed', { jobId: job.id, documentId: job.document_id, error: err.message });
    await pool.query("UPDATE ocr_jobs SET status = 'failed', error = ?, finished_at = NOW() WHERE id = ?", [String(err.message).slice(0, 500), job.id]);
  }
}

async function pump() {
  while (running < concurrency()) {
    // eslint-disable-next-line no-await-in-loop
    const job = await claimNext();
    if (!job) return;
    running += 1;
    runJob(job).finally(() => {
      running -= 1;
      setImmediate(() => pump().catch(() => {}));
    });
  }
}

/** Starts work now if this process runs the queue (any process may call it after enqueueing). */
function kick() {
  if (started) setImmediate(() => pump().catch((err) => logger.error('OCR queue error', { error: err.message })));
}

/** Called once from server.js in the scheduler worker. */
async function startOcrWorker() {
  started = true;
  // Jobs interrupted by a restart go back in the queue.
  await pool.query("UPDATE ocr_jobs SET status = 'queued', started_at = NULL WHERE status = 'running'");
  if (timer) clearInterval(timer);
  timer = setInterval(() => pump().catch((err) => logger.error('OCR queue error', { error: err.message })), POLL_MS);
  timer.unref();
  kick();
}

module.exports = { enqueue, enqueueAfterUpload, status, recent, cancel, startOcrWorker };
