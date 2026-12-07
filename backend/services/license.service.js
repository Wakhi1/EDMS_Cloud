/**
 * services/license.service.js
 * This deployment's license: a signed license file from Docsecure,
 * verified locally, with periodic online check-ins.
 *
 *   install      An admin installs a .lic / .json / .txt file (or enters a
 *                key, and the file is fetched). Its RS256 signature is
 *                verified against LICENSE_SIGNING_PUBLIC_KEY_PEM; tampered,
 *                malformed, wrong-issuer or expired files are rejected.
 *   every start  The stored license is re-verified (signature and issuer).
 *   every check  Pure local evaluation (services/license/licenseState.js):
 *                no network call on login while inside the check-in window.
 *   check-in     Once the window (checkInHours from the license) is nearly
 *                up, a background check-in fetches a fresh signed file:
 *                  valid       -> state refreshed, window restarts
 *                  revoked etc -> access restricted at once
 *                  unreachable -> grace period (graceDays), with a warning
 *   lockout      After window + grace, on the license's own expiry, or on
 *                clock rollback, access is restricted until an online check
 *                succeeds or a new license is installed.
 *
 * The state is kept encrypted (services/license/licenseStore.js). The API
 * may run as several cluster workers, so every change is read-modify-write
 * against the store, and each worker refreshes its cached copy often.
 *
 * Deployments activated before license files existed only have a key in
 * system_settings ('license_key'). They are migrated by fetching the file
 * for that key; if the platform is too old to serve files, the old live
 * /verify check is used.
 */
const { pool } = require('../config/db');
const logger = require('../config/logger');
const licenseFile = require('./license/licenseFile');
const licenseState = require('./license/licenseState');
const defaultStore = require('./license/licenseStore');

const LICENSE_KEY_SETTING = 'license_key';

/** This deployment is single-tenant — every row still tagged with a company_id (users, documents, ...) uses this fixed value. */
const HOME_COMPANY_ID = 1;

const CACHE_TTL_MS = 30 * 1000;
const CLOCK_PERSIST_MS = 60 * 1000;
/** Background check-ins while usable (grace, or nearly due): not more often than this. */
const RETRY_USABLE_MS = 15 * 60 * 1000;
/** While locked, retry sooner so access comes back quickly after reconnecting. */
const RETRY_LOCKED_MS = 60 * 1000;
const FETCH_TIMEOUT_MS = 10 * 1000;

const LOCKED_REASONS = {
  not_installed: 'not_activated',
};

const BUILT_IN_PUBLIC_KEY = require('../config/licensePublicKey');

/** .env's key when it holds a real PEM; otherwise Docsecure's built-in public key. */
function envPublicKey() {
  const fromEnv = String(process.env.LICENSE_SIGNING_PUBLIC_KEY_PEM || '').replace(/\\n/g, '\n');
  return fromEnv.includes('BEGIN') ? fromEnv : BUILT_IN_PUBLIC_KEY;
}

function envIssuer() {
  return process.env.LICENSE_ISSUER || 'Docsecure Eswatini';
}

async function dbLegacyKey() {
  const [[row]] = await pool.query('SELECT setting_value FROM system_settings WHERE setting_key = ?', [LICENSE_KEY_SETTING]);
  return row?.setting_value || null;
}

async function dbStoreKey(licenseKey) {
  await pool.query(
    `INSERT INTO system_settings (setting_key, company_id, setting_value, description)
     VALUES (?, ?, ?, 'The key of the installed license (the signed license itself is kept encrypted in license_state)')
     ON DUPLICATE KEY UPDATE setting_value = ?`,
    [LICENSE_KEY_SETTING, HOME_COMPANY_ID, licenseKey, licenseKey]
  );
}

/** "3d 4h" / "6h" / "expired" — for display of a license's remaining time. */
function formatCountdown(expiresAt, now = Date.now()) {
  const ms = new Date(expiresAt).getTime() - now;
  if (ms <= 0) return 'expired';
  const days = Math.floor(ms / 86400000);
  const hours = Math.floor((ms % 86400000) / 3600000);
  return days > 0 ? `${days}d ${hours}h remaining` : `${hours}h remaining`;
}

/**
 * Everything external is injectable so tests can drive the service with a
 * fake clock, an in-memory store and a fake licensing server.
 */
function createLicenseService(deps = {}) {
  const store = deps.store || defaultStore;
  const fetchImpl = deps.fetch || ((...a) => fetch(...a));
  const clock = deps.now || (() => Date.now());
  const publicKey = deps.publicKey || envPublicKey;
  const issuer = deps.issuer || envIssuer;
  const baseUrl = deps.baseUrl || (() => process.env.PLATFORM_PROVIDER_BASE_URL || '');
  const legacyKey = deps.getLegacyKey || dbLegacyKey;
  const storeKey = deps.storeKey || dbStoreKey;
  const log = deps.logger || logger;

  let cache = null; // { state, terms, problem, loadedAt, persistedSeenAt }
  let inflight = null;
  let lastAttemptAt = 0;
  let legacyMigrationAt = 0;

  const pk = () => (typeof publicKey === 'function' ? publicKey() : publicKey);
  const iss = () => (typeof issuer === 'function' ? issuer() : issuer);
  const base = () => String(typeof baseUrl === 'function' ? baseUrl() : baseUrl || '').replace(/\/+$/, '');

  /** Verifies a stored token's signature (not expiry — evaluate() reports that). */
  function termsFor(token) {
    return licenseFile.verifyToken(token, { publicKey: pk(), issuer: iss(), allowExpired: true });
  }

  async function reload() {
    const { state, tampered } = await store.load();
    let terms = null;
    let problem = tampered ? 'tampered' : null;
    if (state?.token) {
      try {
        terms = termsFor(state.token);
      } catch (err) {
        problem = err.code === 'not_configured' ? 'not_configured' : 'tampered';
        log.error('The stored license failed verification', { code: err.code, error: err.message });
      }
    }
    cache = { state, terms, problem, loadedAt: clock(), persistedSeenAt: state?.lastSeenAt || 0 };
    return cache;
  }

  async function current() {
    if (!cache || clock() - cache.loadedAt > CACHE_TTL_MS || clock() < cache.loadedAt) await reload();
    return cache;
  }

  /** Read-modify-write against the store, so cluster workers don't overwrite each other. */
  async function mutate(fn) {
    const fresh = await reload();
    const next = await fn(fresh.state, fresh);
    if (!next) return cache;
    await store.save(next.state);
    cache = { ...fresh, state: next.state, terms: next.terms !== undefined ? next.terms : fresh.terms, problem: next.problem !== undefined ? next.problem : fresh.problem, loadedAt: clock(), persistedSeenAt: next.state?.lastSeenAt || 0 };
    return cache;
  }

  function problemStatus(problem) {
    if (problem === 'not_configured') {
      return { status: 'not_configured', allowAccess: false, needsCheck: false, message: 'This server has no license public key configured (LICENSE_SIGNING_PUBLIC_KEY_PEM).' };
    }
    return { status: 'tampered', allowAccess: false, needsCheck: false, message: 'The stored license could not be verified — it may have been altered. Install the license file again.' };
  }

  /**
   * The local verdict. Never waits on the network: if a check-in is due it
   * is started in the background.
   */
  async function getStatus() {
    const now = clock();
    const c = await current();
    if (c.problem) return problemStatus(c.problem);
    if (!c.state) return licenseState.evaluate(null, null, now);

    const observed = licenseState.observeClock(c.state, now);
    if (observed.changed) {
      c.state = observed.state;
      // A rollback is recorded at once; a forward clock reading at most once a minute.
      if (observed.rolledBack || (c.state.lastSeenAt || 0) - (c.persistedSeenAt || 0) >= CLOCK_PERSIST_MS) {
        try {
          await mutate((s) => (s ? { state: licenseState.observeClock(s, now).state } : null));
        } catch (err) {
          log.warn('Could not record the license clock reading', { error: err.message });
        }
      }
      if (observed.rolledBack) log.warn('Clock rollback detected — offline license use suspended until an online check', { behindMs: observed.state.rollbackBehindMs });
    }

    const result = licenseState.evaluate(cache.state, cache.terms, now);
    if (result.needsCheck) maybeCheckInBackground(result);
    return result;
  }

  function maybeCheckInBackground(result) {
    if (inflight || !base()) return;
    const retry = result.allowAccess ? RETRY_USABLE_MS : RETRY_LOCKED_MS;
    if (clock() - lastAttemptAt < retry && clock() >= lastAttemptAt) return;
    checkIn('background').catch((err) => log.error('Background license check-in failed', { error: err.message }));
  }

  /** Asks the licensing platform about a key. Never throws. */
  async function askPlatform(licenseKey) {
    const root = base();
    if (!root) return { type: 'unreachable', error: 'The licensing platform address is not configured.' };
    const signal = AbortSignal.timeout(FETCH_TIMEOUT_MS);
    try {
      const res = await fetchImpl(`${root}/licenses/${encodeURIComponent(licenseKey)}/file?format=json`, { signal });
      const serverTime = Date.parse(res.headers?.get?.('date') || '') || null;
      const text = await res.text();
      let body = null;
      try { body = JSON.parse(text); } catch { /* not JSON */ }

      if (res.ok) {
        try {
          const token = licenseFile.extractToken(text);
          const terms = licenseFile.verifyToken(token, { publicKey: pk(), issuer: iss(), now: serverTime || clock(), allowExpired: true });
          if (terms.licenseKey !== licenseKey) return { type: 'unreachable', error: 'The licensing platform returned a different license.' };
          return { type: 'valid', token, terms, serverTime };
        } catch (err) {
          // A response that doesn't verify proves nothing either way.
          return { type: 'unreachable', error: `The licensing platform's answer could not be verified (${err.code || err.message}).` };
        }
      }
      if (body && body.valid === false && body.result) return { type: 'invalid', reason: body.result, serverTime };
      if (res.status === 404) return legacyVerify(licenseKey);
      return { type: 'unreachable', error: `The licensing platform answered ${res.status}.` };
    } catch (err) {
      return { type: 'unreachable', error: err.name === 'TimeoutError' ? 'The licensing platform did not answer in time.' : 'Could not reach the licensing platform.' };
    }
  }

  /** Platforms that predate license files only have GET /verify/:key. */
  async function legacyVerify(licenseKey) {
    try {
      const res = await fetchImpl(`${base()}/verify/${encodeURIComponent(licenseKey)}`, { signal: AbortSignal.timeout(FETCH_TIMEOUT_MS) });
      const serverTime = Date.parse(res.headers?.get?.('date') || '') || null;
      if (!res.ok) return { type: 'unreachable', error: `The licensing platform answered ${res.status}.` };
      const payload = await res.json();
      if (!payload.valid) return { type: 'invalid', reason: payload.result || 'invalid', serverTime };
      return { type: 'valid', legacy: true, payload, serverTime };
    } catch {
      return { type: 'unreachable', error: 'Could not reach the licensing platform.' };
    }
  }

  /** Online check-in for the installed license. Returns the new status. */
  async function checkIn(source = 'manual') {
    if (inflight) return inflight;
    inflight = (async () => {
      lastAttemptAt = clock();
      const c = await current();
      if (!c.state || !c.terms) return getStatus();
      const key = c.terms.licenseKey;
      const outcome = await askPlatform(key);
      const now = clock();
      await mutate((s, fresh) => {
        if (!s || !fresh.terms || fresh.terms.licenseKey !== key) return null; // replaced meanwhile
        const applied = licenseState.applyCheckIn(s, outcome.legacy ? { type: 'valid', serverTime: outcome.serverTime } : outcome, now);
        return { state: applied, terms: outcome.type === 'valid' && outcome.terms ? outcome.terms : fresh.terms, problem: null };
      });
      const level = outcome.type === 'valid' ? 'info' : 'warn';
      log[level]('License check-in', { source, result: outcome.type, reason: outcome.reason, error: outcome.error });
      return getStatus();
    })();
    try {
      return await inflight;
    } finally {
      inflight = null;
    }
  }

  /**
   * Installs a license file (any supported format). Throws LicenseFileError
   * for anything that doesn't verify. The license key is then confirmed
   * online in the background (or straight away with { confirmOnline }).
   */
  async function installLicense(content, { checkOnline = true, expectCompanyCode = null } = {}) {
    const now = clock();
    const before = await reload();
    const effectiveNow = Math.max(now, before.state?.lastSeenAt || 0);
    const { token, terms } = licenseFile.parseAndVerify(content, { publicKey: pk(), issuer: iss(), now: effectiveNow });
    if (expectCompanyCode && terms.companyCode !== expectCompanyCode) {
      throw new licenseFile.LicenseFileError('other_company', 'That license is for a different organization. Sign in as a System Administrator to change organization.');
    }

    await mutate((prev, fresh) => ({
      state: licenseState.installState(prev, token, now, {
        sameKey: !!fresh.terms && fresh.terms.licenseKey === terms.licenseKey,
        issuedAtMs: terms.issuedAtMs,
      }),
      terms,
      problem: null,
    }));
    try {
      await storeKey(terms.licenseKey);
    } catch (err) {
      log.warn('Could not record the license key in settings', { error: err.message });
    }
    log.info('License installed', { companyCode: terms.companyCode, licenseType: terms.licenseType, expiresAt: new Date(terms.expiresAtMs).toISOString() });
    if (checkOnline) checkIn('install').catch(() => {});
    return getStatus();
  }

  /**
   * Activation by key: downloads the signed file for the key and installs
   * it. Returns { activated, reason?, status? }.
   */
  async function activateLicense(licenseKey, { expectCompanyCode = null } = {}) {
    const outcome = await askPlatform(String(licenseKey || '').trim());
    if (outcome.type === 'invalid') return { activated: false, reason: outcome.reason };
    if (outcome.type === 'unreachable') return { activated: false, reason: 'provider_unreachable', error: outcome.error };
    const code = outcome.legacy ? outcome.payload.companyCode : outcome.terms.companyCode;
    if (expectCompanyCode && code !== expectCompanyCode) return { activated: false, reason: 'other_company' };
    if (outcome.legacy) {
      // Old platform: no file to install, keep the key for live checks.
      await storeKey(licenseKey);
      return { activated: true, legacy: true, status: legacyStatus(outcome.payload) };
    }
    await installLicense(outcome.token, { checkOnline: false });
    await mutate((s) => (s ? { state: licenseState.applyCheckIn(s, outcome, clock()) } : null));
    return { activated: true, status: await getStatus() };
  }

  function legacyStatus(p) {
    return {
      status: 'active', allowAccess: true, needsCheck: false, legacy: true, message: 'License active (verified online).',
      companyCode: p.companyCode, companyName: p.companyName, licenseType: p.licenseType, expiresAt: p.expiresAt,
    };
  }

  /** No installed file, but an older key in settings: migrate, or fall back to the live check. */
  async function legacyCheck() {
    const key = await legacyKey().catch(() => null);
    if (!key) return null;
    if (clock() - legacyMigrationAt > RETRY_USABLE_MS || clock() < legacyMigrationAt) {
      legacyMigrationAt = clock();
      const result = await activateLicense(key);
      if (result.activated) return result.status;
      if (result.reason !== 'provider_unreachable') {
        return { status: 'revoked', allowAccess: false, needsCheck: true, reason: result.reason, message: `Docsecure reports this license as ${String(result.reason).replace(/_/g, ' ')}.` };
      }
    }
    const outcome = await legacyVerify(key);
    if (outcome.type === 'valid') return legacyStatus(outcome.payload);
    if (outcome.type === 'invalid') {
      return { status: 'revoked', allowAccess: false, needsCheck: true, reason: outcome.reason,
        message: `Docsecure reports the stored license key as ${String(outcome.reason).replace(/_/g, ' ')}. Install a new license file.` };
    }
    return { status: 'not_installed', allowAccess: false, needsCheck: false, reason: outcome.reason || 'provider_unreachable',
      message: 'No license file is installed and the licensing platform could not confirm the stored key. Install a license file.' };
  }

  /**
   * The enforcement point used by login, the federated sign-in tail and the
   * scheduler. Returns { ok, reason, ...status }.
   */
  async function checkDeploymentLicense(source = 'login') {
    let status = await getStatus();
    if (status.status === 'not_installed') status = (await legacyCheck()) || status;
    if (!status.allowAccess) {
      log.warn('License check failed', { source, status: status.status });
      return { ok: false, reason: LOCKED_REASONS[status.status] || status.reason || status.status, ...status };
    }
    return { ok: true, ...status };
  }

  /** Key of the installed license (or the legacy stored key). */
  async function getStoredLicenseKey() {
    const c = await current();
    if (c.terms?.licenseKey) return c.terms.licenseKey;
    return legacyKey();
  }

  /** The licensed company, from the local license — no network. null if not licensed. */
  async function getLicensedCompany() {
    const status = await checkDeploymentLicense('company_lookup');
    if (!status.ok) return null;
    return { licenseKey: await getStoredLicenseKey(), companyCode: status.companyCode, companyName: status.companyName };
  }

  /** Back-compat for callers that want a live answer for a key. */
  async function verifyLicenseKeyWithProvider(licenseKey) {
    const outcome = await askPlatform(licenseKey);
    if (outcome.type === 'unreachable') return { valid: false, reason: base() ? 'provider_unreachable' : 'not_configured' };
    if (outcome.type === 'invalid') return { valid: false, reason: outcome.reason };
    if (outcome.legacy) return { valid: true, ...outcome.payload };
    return {
      valid: true, companyCode: outcome.terms.companyCode, companyName: outcome.terms.companyName,
      licenseType: outcome.terms.licenseType, expiresAt: new Date(outcome.terms.expiresAtMs).toISOString(),
    };
  }

  return {
    getStatus, checkIn, installLicense, activateLicense, checkDeploymentLicense,
    getStoredLicenseKey, getLicensedCompany, verifyLicenseKeyWithProvider,
    /** For tests: drop the in-memory copy. */
    _reset() { cache = null; inflight = null; lastAttemptAt = 0; legacyMigrationAt = 0; },
  };
}

const service = createLicenseService();

module.exports = {
  HOME_COMPANY_ID,
  createLicenseService,
  formatCountdown,
  LicenseFileError: licenseFile.LicenseFileError,
  ...service,
};
