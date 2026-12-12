/**
 * server.js
 * Application entry point: security middleware, HTTPS-friendly headers,
 * rate limiting, request logging, route mounting, and the central error
 * handler.
 *
 * Encryption in transit: this app should sit behind a TLS-terminating
 * reverse proxy (nginx/IIS) or run with an HTTPS server directly in
 * production. helmet() + hsts below assume TLS is present; see the
 * "Encryption in transit" note in README.md.
 */
// Hosts like cPanel start the app from the site root (startup file
// "edms_api/server.js"); run from this folder so .env and the relative
// ./storage, ./logs, ./backup-tmp paths resolve here, not in public_html.
process.chdir(__dirname);
require("dotenv").config();

// ── Optional multi-core mode ────────────────────────────────────────────
// API_WORKERS=N (or "auto" = one per CPU core, max 8) forks N API
// processes that share the port; the OS balances connections across them
// and a crashed worker is replaced. Unset/1 keeps the single process —
// required on hosts that manage the process themselves (cPanel/Passenger).
// Background schedulers run in exactly one worker so jobs never double-run.
// Note: rate limits are per worker, so the effective limit is N times the
// configured one.
const cluster = require("cluster");
const os = require("os");
const requestedWorkers = String(process.env.API_WORKERS || "1").trim().toLowerCase();
const workerCount = requestedWorkers === "auto"
  ? Math.min(8, Math.max(1, (os.availableParallelism ? os.availableParallelism() : os.cpus().length)))
  : Math.min(32, Math.max(1, parseInt(requestedWorkers, 10) || 1));

if (workerCount > 1 && cluster.isPrimary) {
  const fork = (runsSchedulers) => {
    const worker = cluster.fork({ EDMS_RUN_SCHEDULERS: runsSchedulers ? "1" : "0" });
    worker.runsSchedulers = runsSchedulers;
    return worker;
  };
  for (let i = 0; i < workerCount; i++) fork(i === 0);
  let restarts = 0;
  cluster.on("exit", (worker, code, signal) => {
    console.error("[cluster] worker " + worker.process.pid + " exited (" + (signal || code) + "), restarting");
    // Back off if workers are crash-looping (bad config, DB down).
    restarts++;
    setTimeout(() => { restarts = Math.max(0, restarts - 1); }, 60000);
    setTimeout(() => fork(worker.runsSchedulers), restarts > 5 ? 10000 : 500);
  });
  console.log("[cluster] primary " + process.pid + " started " + workerCount + " API workers");
  return; // eslint-disable-line no-useless-return -- primary does no HTTP work
}
const runSchedulers = process.env.EDMS_RUN_SCHEDULERS !== "0";
const express = require("express");
const helmet = require("helmet");
const cors = require("cors");
const rateLimit = require("express-rate-limit");

const logger = require("./config/logger");
const { testConnection } = require("./config/db");
const requestLogger = require("./middleware/requestLogger.middleware");
const errorHandler = require("./middleware/errorHandler.middleware");
const apiRoutes = require("./routes");
const { startScheduler } = require("./services/capture/scheduler");
const {
  startScheduler: startBackupScheduler,
} = require("./services/backup/scheduler");
const {
  startScheduler: startWorkflowScheduler,
} = require("./services/workflow/scheduler");
const {
  startScheduler: startWorkflowScheduleScheduler,
} = require("./services/workflow/schedule_scheduler");
const {
  runInitialCheck: runInitialLicenseCheck,
  startScheduler: startLicenseScheduler,
} = require("./services/license/scheduler");
const { startPushScheduler } = require("./services/push/scheduler");
const { startAuditRetentionScheduler } = require("./services/audit/retention.scheduler");
const { startOcrWorker } = require("./services/ocrJobs.service");
const { startUploadCleanup } = require("./services/uploadStaging.service");

const app = express();

// Express auto-computes an ETag from the response body by default, with no
// Cache-Control sent alongside it — the browser's HTTP cache is then free to
// serve (or conditionally-revalidate and still reuse) a prior response for
// the same URL regardless of which user/session made the request. Every
// endpoint here returns per-user, RBAC/ACL-filtered data from the same small
// set of URLs (GET /api/documents with no query params, etc.), so that's a
// real bug, not just an inefficiency — confirmed live: sign in as one role,
// view Repository, sign out, sign in as a different role, and the old
// response (or an empty one from the gap in between) keeps showing until a
// request with different query params forces a cache miss. Disable etag
// globally and mark every /api response uncacheable so the browser always
// re-fetches.
app.set("etag", false);
app.use("/api", (req, res, next) => {
  res.set("Cache-Control", "no-store");
  next();
});

// Behind LiteSpeed/nginx the client's address arrives in X-Forwarded-For.
// Trust the first proxy hop so rate limiting and audit IPs see the real
// client instead of the proxy (and express-rate-limit stops rejecting the header).
app.set("trust proxy", Number(process.env.TRUST_PROXY_HOPS ?? 1));

app.use(
  helmet({
    contentSecurityPolicy: false, // configure per-frontend if serving HTML from this app
  }),
);
app.use(
  helmet.hsts({ maxAge: 63072000, includeSubDomains: true, preload: true }),
);

app.use(
  cors({
    origin: process.env.CLIENT_URL || "*",
    credentials: true,
    exposedHeaders: ["X-EDMS-ETag", "Content-Disposition"],
  }),
);

app.use(express.json({ limit: "2mb" }));
// Opt-in, per-user conditional GETs for the app (see the middleware).
app.use("/api", require("./middleware/revalidate.middleware").revalidate);
app.use(express.urlencoded({ extended: true }));
app.use(requestLogger);

const limiter = rateLimit({
  windowMs: Number(process.env.RATE_LIMIT_WINDOW_MS) || 15 * 60 * 1000,
  max: Number(process.env.RATE_LIMIT_MAX) || 300,
  standardHeaders: true,
  legacyHeaders: false,
  // Chunks of a resumable upload have their own, higher limit below: one
  // big file is hundreds of small authenticated requests.
  skip: (req) => isUploadChunk(req),
});
function isUploadChunk(req) {
  return req.method === "PUT" && /^\/uploads\/[a-f0-9]{32}\/chunks\/\d+$/.test(req.path);
}
const chunkLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: Number(process.env.UPLOAD_CHUNK_RATE_LIMIT_MAX) || 6000,
  standardHeaders: true,
  legacyHeaders: false,
  skip: (req) => !isUploadChunk(req),
});
app.use("/api", limiter);
app.use("/api", chunkLimiter);

const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 20,
  standardHeaders: true,
  legacyHeaders: false,
});
app.use("/api/auth", authLimiter);

// /api/license/activate takes an unauthenticated license key from
// whoever's typing — same brute-force concern as /api/auth, same limit.
const licenseLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 20,
  standardHeaders: true,
  legacyHeaders: false,
});
app.use("/api/license", licenseLimiter);

app.get("/health", (req, res) =>
  res.json({
    status: "ok",
    service: "mtn-edms-api",
    time: new Date().toISOString(),
  }),
);

app.use("/api", apiRoutes);

app.use((req, res) =>
  res.status(404).json({ success: false, message: "Not found" }),
);
app.use(errorHandler);

const PORT = process.env.PORT || 4000;

(async () => {
  try {
    await testConnection(logger);
    // Blocking, on purpose: every company's license is checked against
    // Docsecure's platform-provider before this deployment starts
    // accepting connections at all — not fired off in the background
    // after the port is already open. A provider outage doesn't crash
    // the boot (see runInitialCheck's doc comment), but "the server is
    // up" and "licenses have been verified" happen in that order, not a race.
    await runInitialLicenseCheck();
    app.listen(PORT, () =>
      logger.info(`MTN EDMS API listening on port ${PORT}`, {
        env: process.env.NODE_ENV,
      }),
    );
  } catch (err) {
    logger.error("Failed to start server — check DB configuration", {
      error: err.message,
    });
    process.exit(1);
  }

  if (!runSchedulers) return;

  // Background jobs start after the API is up. One failing (e.g. a table
  // missing after an incomplete import) is logged but must not take the
  // whole API down — that used to exit the process and loop into 503s.
  const background = [
    ["capture intake", startScheduler],
    ["backup", startBackupScheduler],
    ["workflow escalation", startWorkflowScheduler],
    ["workflow schedule", startWorkflowScheduleScheduler],
    ["license", startLicenseScheduler],
    ["outbound push", startPushScheduler],
    ["audit retention", startAuditRetentionScheduler],
    ["background OCR", startOcrWorker],
    ["upload staging cleanup", startUploadCleanup],
  ];
  for (const [name, start] of background) {
    try {
      await start();
    } catch (err) {
      logger.error(`Failed to start the ${name} scheduler`, { error: err.message });
    }
  }
})();

process.on("unhandledRejection", (reason) =>
  logger.error("Unhandled promise rejection", {
    reason: reason && reason.stack,
  }),
);
process.on("uncaughtException", (err) =>
  logger.error("Uncaught exception", { error: err.stack }),
);

module.exports = app;
