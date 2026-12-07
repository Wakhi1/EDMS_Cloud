/**
 * test/license.test.js — run with:  npm test   (node --test)
 *
 * Offline licensing: file parsing and signature checks, the state machine
 * (offline use, grace, lockout, clock rollback, re-verification) and the
 * service end to end with a fake clock, an in-memory store and a fake
 * licensing server. Uses a throwaway RSA key pair, never the real one.
 */
const { test, describe, beforeEach } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('crypto');
const jwt = require('jsonwebtoken');

process.env.MASTER_KEK_BASE64 = process.env.MASTER_KEK_BASE64 || crypto.randomBytes(32).toString('base64');

const licenseFile = require('../services/license/licenseFile');
const licenseState = require('../services/license/licenseState');
const licenseStore = require('../services/license/licenseStore');
const { createLicenseService } = require('../services/license.service');

const { HOUR, DAY } = licenseState;
const ISSUER = 'Docsecure Eswatini';
const keys = crypto.generateKeyPairSync('rsa', { modulusLength: 2048, publicKeyEncoding: { type: 'spki', format: 'pem' }, privateKeyEncoding: { type: 'pkcs8', format: 'pem' } });
const otherKeys = crypto.generateKeyPairSync('rsa', { modulusLength: 2048, publicKeyEncoding: { type: 'spki', format: 'pem' }, privateKeyEncoding: { type: 'pkcs8', format: 'pem' } });

const T0 = Date.UTC(2026, 11, 1, 8, 0, 0); // fixed "now" for the tests
const LICENSE_KEY = '0f6c1c9e-1111-4a4a-9b9b-123456789abc';

function sign(overrides = {}, { privateKey = keys.privateKey, iat = T0 } = {}) {
  const claims = {
    typ: 'license-file', sub: 'MTN', companyId: 7, licenseKey: LICENSE_KEY, companyCode: 'MTN', companyName: 'MTN Eswatini',
    licenseType: 'subscription', maxUsers: 50, storageQuotaBytes: null, enabledModules: ['capture'],
    checkInHours: 24, graceDays: 7, iat: Math.floor(iat / 1000), exp: Math.floor((T0 + 365 * DAY) / 1000), iss: ISSUER, jti: LICENSE_KEY,
    ...overrides,
  };
  return jwt.sign(claims, privateKey, { algorithm: 'RS256' });
}

function envelope(token) {
  return { format: 'docsecure-license', version: 1, issuer: ISSUER, generatedAt: new Date(T0).toISOString(), license: { company: 'MTN' }, signature: { alg: 'RS256', token } };
}
const asJson = (token) => JSON.stringify(envelope(token), null, 2);
function asLic(token) {
  const b64 = Buffer.from(JSON.stringify(envelope(token))).toString('base64').match(/.{1,64}/g).join('\n');
  return `${licenseFile.BEGIN}\n${b64}\n${licenseFile.END}\n`;
}
const asTxt = (token) => `Docsecure license\nCompany: MTN Eswatini\nExpires: 2027-12-01\n\n${asLic(token)}`;

const verifyOpts = { publicKey: keys.publicKey, issuer: ISSUER, now: T0 };

// ── 1. Parsing and signature verification ─────────────────────────────
describe('license file parsing and verification', () => {
  const token = sign();
  for (const [name, content] of [['.lic', asLic(token)], ['.json', asJson(token)], ['.txt', asTxt(token)], ['bare token', token]]) {
    test(`accepts a valid ${name} file`, () => {
      const { terms } = licenseFile.parseAndVerify(content, verifyOpts);
      assert.equal(terms.licenseKey, LICENSE_KEY);
      assert.equal(terms.companyCode, 'MTN');
      assert.equal(terms.checkInHours, 24);
      assert.equal(terms.graceDays, 7);
    });
  }

  test('ignores the readable copy — only the signed token counts', () => {
    const env = envelope(token);
    env.license.company = 'Someone Else';
    env.license.expiresAt = '2099-01-01';
    const { terms } = licenseFile.parseAndVerify(JSON.stringify(env), verifyOpts);
    assert.equal(terms.companyCode, 'MTN');
    assert.equal(terms.expiresAtMs, T0 + 365 * DAY - ((T0 + 365 * DAY) % 1000));
  });

  test('rejects a tampered token (payload edited)', () => {
    const [h, p, s] = token.split('.');
    const claims = JSON.parse(Buffer.from(p, 'base64url').toString());
    claims.maxUsers = 5000;
    const forged = `${h}.${Buffer.from(JSON.stringify(claims)).toString('base64url')}.${s}`;
    assert.throws(() => licenseFile.parseAndVerify(asJson(forged), verifyOpts), { code: 'signature_invalid' });
  });

  test('rejects a tampered .lic block', () => {
    // signature bytes changed inside the armored block
    const sigFlipped = token.slice(0, -6) + (token.slice(-6, -5) === 'A' ? 'B' : 'A') + token.slice(-5);
    assert.throws(() => licenseFile.parseAndVerify(asLic(sigFlipped), verifyOpts), { code: 'signature_invalid' });
    // a line of the block lost or damaged
    const lic = asLic(token);
    for (const damaged of [lic.replace(/\n[A-Za-z0-9+/=]{64}\n/, '\n'), lic.replace(/\n[A-Za-z0-9+/=]{64}\n/, '\n#!\n')]) {
      assert.notEqual(damaged, lic);
      assert.throws(() => licenseFile.parseAndVerify(damaged, verifyOpts), (e) => ['malformed', 'signature_invalid'].includes(e.code));
    }
  });

  test('rejects a license signed by another key', () => {
    assert.throws(() => licenseFile.parseAndVerify(asLic(sign({}, { privateKey: otherKeys.privateKey })), verifyOpts), { code: 'signature_invalid' });
  });

  test('rejects malformed input', () => {
    for (const bad of ['', 'hello', '{"format":"other"}', `${licenseFile.BEGIN}\nnot-base64!!\n${licenseFile.END}`, `${licenseFile.BEGIN}\nAAAA`, 'a.b']) {
      assert.throws(() => licenseFile.parseAndVerify(bad, verifyOpts), { code: 'malformed' }, `input: ${bad.slice(0, 20)}`);
    }
  });

  test('rejects an expired license', () => {
    assert.throws(() => licenseFile.parseAndVerify(asLic(sign({ exp: Math.floor((T0 - DAY) / 1000) })), verifyOpts), { code: 'expired' });
  });

  test('rejects the wrong issuer, accepts the issuer in any case', () => {
    assert.throws(() => licenseFile.parseAndVerify(asLic(sign({ iss: 'Someone' })), verifyOpts), { code: 'wrong_issuer' });
    assert.ok(licenseFile.parseAndVerify(asLic(sign({ iss: 'docsecure ESWATINI' })), verifyOpts));
  });

  test('accepts EDMS licenses (and older ones with no product), rejects other products', () => {
    assert.equal(licenseFile.parseAndVerify(asLic(sign({ product: 'edms', productName: 'Docsecure EDMS' })), verifyOpts).terms.product, 'edms');
    assert.equal(licenseFile.parseAndVerify(asLic(sign()), verifyOpts).terms.product, 'edms');
    assert.throws(() => licenseFile.parseAndVerify(asLic(sign({ product: 'hr', productName: 'Docsecure HR' })), verifyOpts), { code: 'wrong_product', message: /Docsecure HR/ });
  });

  test('the built-in Docsecure public key is a valid RSA key', () => {
    const key = require('crypto').createPublicKey(require('../config/licensePublicKey'));
    assert.equal(key.asymmetricKeyType, 'rsa');
    assert.equal(key.asymmetricKeyDetails.modulusLength, 2048);
  });

  test('refuses to verify without a configured public key', () => {
    assert.throws(() => licenseFile.parseAndVerify(asLic(token), { ...verifyOpts, publicKey: '' }), { code: 'not_configured' });
  });
});

// ── 2. State machine ──────────────────────────────────────────────────
describe('license state', () => {
  const terms = licenseFile.verifyToken(sign(), verifyOpts);
  const fresh = () => licenseState.installState(null, 'tok', T0);

  test('offline use within the check-in window needs no network', () => {
    const s = fresh();
    const r = licenseState.evaluate(s, terms, T0 + 12 * HOUR);
    assert.equal(r.status, 'active');
    assert.equal(r.allowAccess, true);
    assert.equal(r.needsCheck, false);
  });

  test('asks for a check-in shortly before the window ends, still active', () => {
    const r = licenseState.evaluate(fresh(), terms, T0 + 22 * HOUR);
    assert.equal(r.status, 'active');
    assert.equal(r.needsCheck, true);
  });

  test('server unreachable after the window: grace period with a warning', () => {
    let s = licenseState.applyCheckIn(fresh(), { type: 'unreachable', error: 'offline' }, T0 + 25 * HOUR);
    const r = licenseState.evaluate(s, terms, T0 + 25 * HOUR);
    assert.equal(r.status, 'grace');
    assert.equal(r.allowAccess, true);
    assert.match(r.warning, /Reconnect/);
    assert.equal(r.lastCheckError, 'offline');
    assert.equal(r.graceEndsAt, new Date(T0 + 24 * HOUR + 7 * DAY).toISOString());
  });

  test('grace expiry locks the EDMS', () => {
    const r = licenseState.evaluate(fresh(), terms, T0 + 24 * HOUR + 7 * DAY + 1);
    assert.equal(r.status, 'lapsed');
    assert.equal(r.allowAccess, false);
  });

  test('successful re-verification ends grace and restarts the window', () => {
    const at = T0 + 3 * DAY;
    const s = licenseState.applyCheckIn(fresh(), { type: 'valid', serverTime: at }, at);
    const r = licenseState.evaluate(s, terms, at + 23 * HOUR);
    assert.equal(r.status, 'active');
    assert.equal(r.lastOnlineCheckAt, new Date(at).toISOString());
  });

  test('re-verification after lapse restores access', () => {
    const at = T0 + 30 * DAY;
    assert.equal(licenseState.evaluate(fresh(), terms, at).status, 'lapsed');
    const s = licenseState.applyCheckIn(fresh(), { type: 'valid', serverTime: at }, at);
    assert.equal(licenseState.evaluate(s, terms, at).status, 'active');
  });

  test('revoked or invalid locks at once, even inside the window', () => {
    const s = licenseState.applyCheckIn(fresh(), { type: 'invalid', reason: 'revoked' }, T0 + HOUR);
    const r = licenseState.evaluate(s, terms, T0 + HOUR);
    assert.equal(r.status, 'revoked');
    assert.equal(r.allowAccess, false);
  });

  test('clock rollback is detected and suspends offline use', () => {
    let s = licenseState.observeClock(fresh(), T0 + 10 * HOUR).state;
    const o = licenseState.observeClock(s, T0 + 2 * HOUR);
    assert.equal(o.rolledBack, true);
    s = o.state;
    assert.equal(s.lastSeenAt, T0 + 10 * HOUR, 'lastSeenAt never moves backwards');
    const r = licenseState.evaluate(s, terms, T0 + 2 * HOUR);
    assert.equal(r.status, 'clock_rollback');
    assert.equal(r.allowAccess, false);
    // Putting the clock right again does not clear it on its own...
    s = licenseState.observeClock(s, T0 + 11 * HOUR).state;
    assert.equal(licenseState.evaluate(s, terms, T0 + 11 * HOUR).status, 'clock_rollback');
    // ...only an online check does.
    s = licenseState.applyCheckIn(s, { type: 'valid', serverTime: T0 + 11 * HOUR }, T0 + 2 * HOUR);
    assert.equal(licenseState.evaluate(s, terms, T0 + 11 * HOUR).status, 'active');
  });

  test('small clock corrections are tolerated', () => {
    const s = licenseState.observeClock(fresh(), T0 + HOUR).state;
    const o = licenseState.observeClock(s, T0 + HOUR - 5 * 60 * 1000);
    assert.equal(o.rolledBack, false);
  });

  test('a rolled-back clock cannot revive an expired license', () => {
    const shortTerms = { ...terms, expiresAtMs: T0 + 2 * DAY, checkInHours: 24 * 365 };
    let s = licenseState.observeClock(fresh(), T0 + 3 * DAY).state;
    s = licenseState.applyCheckIn(s, { type: 'valid', serverTime: T0 + 3 * DAY }, T0 + 3 * DAY);
    assert.equal(licenseState.evaluate(s, shortTerms, T0 + DAY).status, 'expired');
  });

  test('installing a new file keeps the rollback flag; same key keeps check-in history', () => {
    let s = licenseState.observeClock(fresh(), T0 + 10 * HOUR).state;
    s = licenseState.observeClock(s, T0).state;
    const reinstalled = licenseState.installState(s, 'tok2', T0, { sameKey: true });
    assert.ok(reinstalled.rollbackDetectedAt);
    const checked = licenseState.applyCheckIn(fresh(), { type: 'valid', serverTime: T0 + DAY }, T0 + DAY);
    assert.equal(licenseState.installState(checked, 'tok2', T0 + DAY, { sameKey: true }).lastOnlineCheckAt, T0 + DAY);
    assert.equal(licenseState.installState(checked, 'tok2', T0 + DAY, { sameKey: false }).lastOnlineCheckAt, null);
  });

  test('re-installing a revoked license keeps it revoked unless re-signed later', () => {
    const revoked = licenseState.applyCheckIn(fresh(), { type: 'invalid', reason: 'revoked' }, T0 + DAY);
    assert.ok(licenseState.installState(revoked, 'tok', T0 + DAY, { sameKey: true, issuedAtMs: T0 }).revoked);
    assert.equal(licenseState.installState(revoked, 'tok', T0 + 2 * DAY, { sameKey: true, issuedAtMs: T0 + 2 * DAY }).revoked, null);
  });

  test('an old file never starts a fresh offline window', () => {
    const oldTerms = { ...terms, issuedAtMs: T0 - 60 * DAY };
    const s = licenseState.installState(null, 'tok', T0);
    assert.equal(licenseState.evaluate(s, oldTerms, T0).status, 'lapsed');
  });
});

// ── 3. Encrypted store ────────────────────────────────────────────────
describe('license store encryption', () => {
  test('round-trips the state', () => {
    const state = { token: 'abc', lastSeenAt: T0 };
    assert.deepEqual(licenseStore.open(licenseStore.seal(state)), state);
  });

  test('a hand-edited blob fails to decrypt', () => {
    const blob = licenseStore.seal({ token: 'abc', lastSeenAt: T0 });
    const raw = Buffer.from(blob.slice(3), 'base64');
    raw[raw.length - 1] ^= 1;
    assert.throws(() => licenseStore.open(`v1.${raw.toString('base64')}`));
  });

  test('a blob sealed with another key fails to decrypt', () => {
    const blob = licenseStore.seal({ token: 'abc' });
    const saved = process.env.MASTER_KEK_BASE64;
    process.env.MASTER_KEK_BASE64 = crypto.randomBytes(32).toString('base64');
    try {
      assert.throws(() => licenseStore.open(blob));
    } finally {
      process.env.MASTER_KEK_BASE64 = saved;
    }
  });
});

// ── 4. Service end to end (fake clock, store and licensing server) ───
describe('license service', () => {
  let now;
  let stored;
  let server; // { mode: 'ok'|'down'|'revoked'|'tampered', calls }
  let svc;

  function memoryStore() {
    return {
      async load() {
        if (stored === 'garbage') return { state: null, tampered: true };
        return { state: stored ? JSON.parse(stored) : null, tampered: false };
      },
      async save(state) { stored = JSON.stringify(state); },
    };
  }

  function fakeFetch(url) {
    server.calls.push(url);
    const date = new Date(server.time ?? now).toUTCString();
    const headers = { get: (h) => (h.toLowerCase() === 'date' ? date : null) };
    if (server.mode === 'down') return Promise.reject(new TypeError('fetch failed'));
    if (server.mode === 'revoked') return Promise.resolve({ ok: false, status: 403, headers, text: async () => JSON.stringify({ valid: false, result: 'revoked' }) });
    if (server.mode === 'tampered') return Promise.resolve({ ok: true, status: 200, headers, text: async () => asJson(sign({}, { privateKey: otherKeys.privateKey })) });
    return Promise.resolve({ ok: true, status: 200, headers, text: async () => asJson(sign({}, { iat: server.time ?? now })) });
  }

  const silent = { info() {}, warn() {}, error() {} };

  beforeEach(() => {
    now = T0;
    stored = null;
    server = { mode: 'ok', calls: [] };
    svc = createLicenseService({
      store: memoryStore(), fetch: fakeFetch, now: () => now, publicKey: keys.publicKey, issuer: ISSUER,
      baseUrl: 'https://licensing.test/api', getLegacyKey: async () => null, storeKey: async () => {}, logger: silent,
    });
  });

  const settle = () => new Promise((r) => setTimeout(r, 10));

  test('not installed locks with not_activated', async () => {
    const r = await svc.checkDeploymentLicense('login');
    assert.equal(r.ok, false);
    assert.equal(r.reason, 'not_activated');
  });

  test('install, then log in offline with no network calls', async () => {
    server.mode = 'down';
    await svc.installLicense(asLic(sign()), { checkOnline: false });
    server.calls.length = 0;
    for (const h of [1, 6, 12, 20]) {
      now = T0 + h * HOUR;
      const r = await svc.checkDeploymentLicense('login');
      assert.equal(r.ok, true);
      assert.equal(r.status, 'active');
    }
    assert.equal(server.calls.length, 0, 'no network call on login inside the window');
  });

  test('rejects tampered and expired files at install', async () => {
    const [h, p, s] = sign().split('.');
    const claims = JSON.parse(Buffer.from(p, 'base64url').toString());
    claims.maxUsers = 999;
    await assert.rejects(svc.installLicense(asJson(`${h}.${Buffer.from(JSON.stringify(claims)).toString('base64url')}.${s}`)), { code: 'signature_invalid' });
    await assert.rejects(svc.installLicense(asLic(sign({ exp: Math.floor((T0 - 1000) / 1000) }))), { code: 'expired' });
    assert.equal(stored, null);
  });

  test('a stored state that fails to decrypt is treated as tampered', async () => {
    stored = 'garbage';
    const r = await svc.checkDeploymentLicense('login');
    assert.equal(r.ok, false);
    assert.equal(r.status, 'tampered');
  });

  test('a stored token is re-verified at start-up', async () => {
    await svc.installLicense(asLic(sign()), { checkOnline: false });
    const st = JSON.parse(stored);
    st.token = sign({}, { privateKey: otherKeys.privateKey });
    stored = JSON.stringify(st);
    svc._reset();
    assert.equal((await svc.getStatus()).status, 'tampered');
  });

  test('check-in due + server down → grace, then lapse; reconnecting restores access', async () => {
    await svc.installLicense(asLic(sign()), { checkOnline: false });
    server.mode = 'down';
    now = T0 + 25 * HOUR;
    let r = await svc.checkDeploymentLicense('login');
    assert.equal(r.status, 'grace');
    assert.equal(r.ok, true);
    await settle(); // background check-in ran and failed
    assert.ok(server.calls.length >= 1);
    r = await svc.getStatus();
    assert.equal(r.status, 'grace');
    assert.ok(r.lastCheckError);

    now = T0 + 24 * HOUR + 7 * DAY + HOUR;
    svc._reset();
    r = await svc.checkDeploymentLicense('login');
    assert.equal(r.ok, false);
    assert.equal(r.status, 'lapsed');
    await settle(); // let the background retry (still offline) finish

    server.mode = 'ok';
    r = await svc.checkIn('manual');
    assert.equal(r.status, 'active');
    assert.equal(r.allowAccess, true);
  });

  test('the server reporting revoked locks immediately', async () => {
    await svc.installLicense(asLic(sign()), { checkOnline: false });
    server.mode = 'revoked';
    const r = await svc.checkIn('manual');
    assert.equal(r.status, 'revoked');
    assert.equal(r.allowAccess, false);
  });

  test('an unverifiable server answer counts as unreachable, not as valid', async () => {
    await svc.installLicense(asLic(sign()), { checkOnline: false });
    server.mode = 'tampered';
    now = T0 + 25 * HOUR;
    const r = await svc.checkIn('manual');
    assert.equal(r.status, 'grace');
    assert.match(r.lastCheckError, /could not be verified/);
  });

  test('clock rollback suspends offline use until an online check succeeds', async () => {
    await svc.installLicense(asLic(sign()), { checkOnline: false });
    now = T0 + 10 * HOUR;
    assert.equal((await svc.getStatus()).status, 'active');
    server.mode = 'down';
    now = T0 + 2 * HOUR; // someone winds the clock back
    let r = await svc.checkDeploymentLicense('login');
    assert.equal(r.status, 'clock_rollback');
    assert.equal(r.ok, false);
    // survives a restart (it was persisted)
    svc._reset();
    assert.equal((await svc.getStatus()).status, 'clock_rollback');
    await settle(); // background retry while still offline
    // Reconnecting without fixing the clock is not enough: the server's
    // Date header re-anchors the history, so the wrong clock still shows.
    server.mode = 'ok';
    server.time = T0 + 10 * HOUR + 5 * 60 * 1000;
    r = await svc.checkIn('manual');
    assert.equal(r.status, 'clock_rollback');
    await settle();
    // Correct the clock and reconnect: access comes back.
    now = server.time;
    r = await svc.checkIn('manual');
    assert.equal(r.status, 'active');
  });

  test('periodic re-verification refreshes the license and keeps it active', async () => {
    await svc.installLicense(asLic(sign()), { checkOnline: false });
    let day = 0;
    for (; day < 10; day++) {
      now = T0 + day * DAY + 22 * HOUR; // inside the early-check window each day
      server.time = now;
      await svc.getStatus();
      await settle();
      now += 3 * HOUR;
      const r = await svc.checkDeploymentLicense('login');
      assert.equal(r.status, 'active', `day ${day}`);
    }
  });

  test('activation by key downloads, verifies and installs the file', async () => {
    const r = await svc.activateLicense(LICENSE_KEY);
    assert.equal(r.activated, true);
    assert.equal(r.status.status, 'active');
    assert.ok(r.status.lastOnlineCheckAt);
  });

  test('activation refuses another company when asked to keep the same one', async () => {
    const r = await svc.activateLicense(LICENSE_KEY, { expectCompanyCode: 'OTHER' });
    assert.equal(r.activated, false);
    assert.equal(r.reason, 'other_company');
    assert.equal(stored, null);
  });
});
