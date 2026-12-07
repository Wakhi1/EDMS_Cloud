/**
 * services/license/licenseState.js
 * The license state machine. Pure functions — every one takes `now` — so
 * offline behaviour, clock rollback and grace expiry can be tested without
 * waiting or touching the system clock.
 *
 * State (persisted encrypted by licenseStore.js):
 *   token               the installed signed license (JWT)
 *   installedAt         ms
 *   lastOnlineCheckAt   ms of the last check-in the server confirmed (null = never)
 *   lastCheckAttemptAt  ms of the last attempt, successful or not
 *   lastCheckError      why the last attempt failed (network), or null
 *   lastSeenAt          the latest time this server's clock has shown
 *   rollbackDetectedAt  set when the clock goes backwards noticeably; cleared
 *                       only by a successful online check
 *   revoked             { reason, at } once the server says the license is
 *                       revoked/suspended/expired/unknown; cleared by a
 *                       successful check or a new license
 *
 * Statuses:
 *   active          within the check-in window — fully usable, no network needed
 *   grace           check-in overdue, server unreachable — usable, with a warning
 *   lapsed          check-in window + grace both passed — locked until it reconnects
 *   clock_rollback  the clock went backwards — locked until an online check succeeds
 *   revoked         the server reported the license invalid — locked
 *   expired         past the license's own expiry — locked
 *   not_installed   no license
 */

const HOUR = 3600 * 1000;
const DAY = 24 * HOUR;

/** How far the clock may step back before it counts as rollback (NTP corrections, DST mistakes). */
const ROLLBACK_TOLERANCE_MS = 10 * 60 * 1000;

/** Warn this long before the license's own expiry. */
const EXPIRY_WARNING_MS = 14 * DAY;

/** Check in a little before the window closes, so normal operation never touches grace. */
const EARLY_CHECK_FRACTION = 0.9;

const ms = (v) => (v instanceof Date ? v.getTime() : Number(v));

/**
 * Records the current clock reading. If it is noticeably earlier than the
 * latest time already seen, flags rollback (sticky until an online check)
 * and does not move lastSeenAt backwards. Returns { state, rolledBack, changed }.
 */
function observeClock(state, now, toleranceMs = ROLLBACK_TOLERANCE_MS) {
  if (!state) return { state, rolledBack: false, changed: false };
  const t = ms(now);
  const seen = state.lastSeenAt || 0;
  if (seen && t < seen - toleranceMs) {
    const changed = !state.rollbackDetectedAt;
    return { state: changed ? { ...state, rollbackDetectedAt: t, rollbackBehindMs: seen - t } : state, rolledBack: true, changed };
  }
  if (t > seen) return { state: { ...state, lastSeenAt: t }, rolledBack: false, changed: true };
  return { state, rolledBack: false, changed: false };
}

/** Evaluates access. `terms` are the verified claims (licenseFile.verifyToken). */
function evaluate(state, terms, now) {
  if (!state || !state.token || !terms) {
    return { status: 'not_installed', allowAccess: false, needsCheck: false, message: 'No license is installed.' };
  }
  const t = ms(now);
  // Never let a backwards clock make time "younger" than what we've seen.
  const effectiveNow = Math.max(t, state.lastSeenAt || 0);
  const base = {
    licenseKey: terms.licenseKey,
    companyCode: terms.companyCode,
    companyName: terms.companyName,
    licenseType: terms.licenseType,
    expiresAt: new Date(terms.expiresAtMs).toISOString(),
    checkInHours: terms.checkInHours,
    graceDays: terms.graceDays,
    maxUsers: terms.maxUsers,
    enabledModules: terms.enabledModules,
    lastOnlineCheckAt: state.lastOnlineCheckAt ? new Date(state.lastOnlineCheckAt).toISOString() : null,
    lastCheckAttemptAt: state.lastCheckAttemptAt ? new Date(state.lastCheckAttemptAt).toISOString() : null,
    lastCheckError: state.lastCheckError || null,
  };

  if (state.revoked) {
    return { ...base, status: 'revoked', allowAccess: false, needsCheck: true, reason: state.revoked.reason,
      message: `Docsecure reports this license as ${String(state.revoked.reason || 'invalid').replace(/_/g, ' ')}. Install a new license or contact Docsecure.` };
  }
  if (terms.expiresAtMs <= effectiveNow) {
    return { ...base, status: 'expired', allowAccess: false, needsCheck: true, message: 'This license has expired. Install a renewed license.' };
  }
  if (state.rollbackDetectedAt) {
    const behindMin = Math.round((state.rollbackBehindMs || 0) / 60000);
    return { ...base, status: 'clock_rollback', allowAccess: false, needsCheck: true,
      message: `The server clock went back${behindMin ? ` by about ${behindMin >= 120 ? `${Math.round(behindMin / 60)} hours` : `${behindMin} minutes`}` : ''}. Offline use is suspended until the license is confirmed online — correct the clock and reconnect.` };
  }

  const windowMs = terms.checkInHours * HOUR;
  const graceMs = terms.graceDays * DAY;
  const baseline = Math.max(state.lastOnlineCheckAt || 0, terms.issuedAtMs || 0);
  const checkDueAt = baseline + windowMs;
  const graceEndsAt = checkDueAt + graceMs;
  const refreshAt = baseline + windowMs * EARLY_CHECK_FRACTION;
  const timing = {
    checkDueAt: new Date(checkDueAt).toISOString(),
    graceEndsAt: new Date(graceEndsAt).toISOString(),
  };

  if (effectiveNow < checkDueAt) {
    const expiringSoon = terms.expiresAtMs - effectiveNow < EXPIRY_WARNING_MS;
    return {
      ...base, ...timing, status: 'active', allowAccess: true, needsCheck: effectiveNow >= refreshAt,
      warning: expiringSoon ? `The license expires on ${new Date(terms.expiresAtMs).toDateString()}. Install a renewal before then.` : null,
      message: 'License active.',
    };
  }
  if (effectiveNow < graceEndsAt) {
    const left = graceEndsAt - effectiveNow;
    const leftText = left >= DAY ? `${Math.ceil(left / DAY)} day${Math.ceil(left / DAY) === 1 ? '' : 's'}` : `${Math.max(1, Math.ceil(left / HOUR))} hour${Math.ceil(left / HOUR) === 1 ? '' : 's'}`;
    return {
      ...base, ...timing, status: 'grace', allowAccess: true, needsCheck: true, graceRemainingMs: left,
      warning: `The license could not be confirmed online. Reconnect this server to the internet within ${leftText}, or the EDMS will lock.`,
      message: 'Working offline (grace period).',
    };
  }
  return { ...base, ...timing, status: 'lapsed', allowAccess: false, needsCheck: true,
    message: 'The license has not been confirmed online for too long. Reconnect this server to the internet, then check again.' };
}

/**
 * Applies the result of an online check-in.
 *   { type: 'valid', token?, serverTime? }  — confirmed; optional refreshed token
 *   { type: 'invalid', reason }             — revoked / suspended / expired / not_found …
 *   { type: 'unreachable', error }          — network or server trouble: no change, grace applies
 * serverTime (the response's Date header) is trusted over the local clock
 * when the server confirmed the license.
 */
function applyCheckIn(state, outcome, now) {
  const t = ms(now);
  const next = { ...state, lastCheckAttemptAt: t };
  if (outcome.type === 'valid') {
    const trusted = outcome.serverTime && Number.isFinite(ms(outcome.serverTime)) ? ms(outcome.serverTime) : t;
    return {
      ...next,
      token: outcome.token || state.token,
      lastOnlineCheckAt: trusted,
      lastSeenAt: trusted, // re-anchored to the server's clock
      rollbackDetectedAt: null,
      rollbackBehindMs: null,
      revoked: null,
      lastCheckError: null,
    };
  }
  if (outcome.type === 'invalid') {
    return { ...next, revoked: { reason: outcome.reason || 'invalid', at: t }, lastCheckError: null };
  }
  return { ...next, lastCheckError: outcome.error || 'Could not reach the licensing server' };
}

/**
 * A fresh state for a newly installed license. Keeps the clock history
 * (lastSeenAt, rollback flag) of the previous one, so installing a file
 * never clears a rollback. Re-installing the same license key keeps its
 * check-in history, and keeps a revocation unless the new file was signed
 * after the revocation was seen (i.e. Docsecure reinstated it).
 */
function installState(previous, token, now, { sameKey = false, issuedAtMs = 0 } = {}) {
  const t = ms(now);
  const keepRevoked = sameKey && previous?.revoked && issuedAtMs <= previous.revoked.at;
  return {
    token,
    installedAt: t,
    lastOnlineCheckAt: sameKey ? previous?.lastOnlineCheckAt || null : null,
    lastCheckAttemptAt: null,
    lastCheckError: null,
    lastSeenAt: Math.max(previous?.lastSeenAt || 0, t),
    rollbackDetectedAt: previous?.rollbackDetectedAt || null,
    rollbackBehindMs: previous?.rollbackBehindMs || null,
    revoked: keepRevoked ? previous.revoked : null,
  };
}

module.exports = { observeClock, evaluate, applyCheckIn, installState, ROLLBACK_TOLERANCE_MS, EARLY_CHECK_FRACTION, HOUR, DAY };
