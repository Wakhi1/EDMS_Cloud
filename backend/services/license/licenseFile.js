/**
 * services/license/licenseFile.js
 * Parses and verifies Docsecure license files. Pure: no database, no
 * network, no clock of its own — `now` is passed in so tests can control it.
 *
 * Accepted inputs (whatever the customer downloaded):
 *   .json  the envelope   { format: 'docsecure-license', signature: { token } }
 *   .lic   -----BEGIN DOCSECURE LICENSE----- base64(envelope) -----END ...-----
 *   .txt   a readable summary with the same BEGIN/END block inside
 *   a bare signed token (JWT) pasted on its own
 *
 * Only the signed token is trusted. Every term (company, expiry, check-in
 * interval, grace period, limits, modules) comes from its verified claims;
 * the readable copy in the envelope is ignored.
 */
const jwt = require('jsonwebtoken');

const BEGIN = '-----BEGIN DOCSECURE LICENSE-----';
const END = '-----END DOCSECURE LICENSE-----';
const MAX_BYTES = 64 * 1024;

const DEFAULT_CHECK_IN_HOURS = 24;
const DEFAULT_GRACE_DAYS = 7;

class LicenseFileError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code; // malformed | signature_invalid | expired | wrong_issuer | not_yet_valid | not_configured
  }
}

function fromEnvelope(obj) {
  if (obj && obj.format === 'docsecure-license' && obj.signature && typeof obj.signature.token === 'string') return obj.signature.token;
  return null;
}

/** Extracts the signed token from any supported file format. Throws LicenseFileError('malformed'). */
function extractToken(input) {
  const text = Buffer.isBuffer(input) ? input.toString('utf8') : String(input ?? '');
  if (!text.trim()) throw new LicenseFileError('malformed', 'The license file is empty.');
  if (text.length > MAX_BYTES) throw new LicenseFileError('malformed', 'That file is too large to be a license.');
  const trimmed = text.replace(/^﻿/, '').trim();

  // Armored block (.lic, .txt)
  const start = trimmed.indexOf(BEGIN);
  if (start >= 0) {
    const end = trimmed.indexOf(END, start);
    if (end < 0) throw new LicenseFileError('malformed', 'The license block is incomplete (no END line).');
    const b64 = trimmed.slice(start + BEGIN.length, end).replace(/\s+/g, '');
    let envelope;
    try {
      envelope = JSON.parse(Buffer.from(b64, 'base64').toString('utf8'));
    } catch {
      throw new LicenseFileError('malformed', 'The license block is damaged.');
    }
    const token = fromEnvelope(envelope);
    if (!token) throw new LicenseFileError('malformed', 'The license block is not a Docsecure license.');
    return token;
  }

  // JSON envelope (.json)
  if (trimmed.startsWith('{')) {
    let envelope;
    try {
      envelope = JSON.parse(trimmed);
    } catch {
      throw new LicenseFileError('malformed', 'The license file is not valid JSON.');
    }
    const token = fromEnvelope(envelope);
    if (!token) throw new LicenseFileError('malformed', 'That JSON file is not a Docsecure license.');
    return token;
  }

  // Bare token
  if (/^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$/.test(trimmed)) return trimmed;
  throw new LicenseFileError('malformed', 'That file is not a Docsecure license (.lic, .json or .txt).');
}

function normIssuer(v) {
  return String(v || '').trim().toLowerCase();
}

/**
 * Verifies a token's RS256 signature, issuer and expiry against the trusted
 * public key. Returns normalised terms. Throws LicenseFileError.
 * `now` is a Date or ms; expiry is checked against it, not the system clock.
 * allowExpired skips the expiry check (re-verifying a stored license at
 * start-up: an expired one should show as expired, not as tampered).
 */
/** The product code this system accepts in a license's `product` claim. */
const PRODUCT_CODE = 'edms';

function verifyToken(token, { publicKey, issuer, now = Date.now(), allowExpired = false, product = PRODUCT_CODE } = {}) {
  if (!publicKey || !String(publicKey).includes('BEGIN')) {
    throw new LicenseFileError('not_configured', 'This server has no license public key configured (LICENSE_SIGNING_PUBLIC_KEY_PEM).');
  }
  let claims;
  try {
    // Expiry is checked below against the caller's `now` (which may be the
    // latest time this server has ever seen, so winding the clock back
    // can't revive an expired license).
    claims = jwt.verify(token, publicKey, { algorithms: ['RS256'], ignoreExpiration: true, ignoreNotBefore: true });
  } catch (err) {
    if (err.name === 'JsonWebTokenError' && /signature/i.test(err.message)) throw new LicenseFileError('signature_invalid', 'The license signature is not valid — the file was changed or was not issued by Docsecure.');
    throw new LicenseFileError(err.name === 'JsonWebTokenError' && /malformed|invalid token|jwt/i.test(err.message) ? 'malformed' : 'signature_invalid', 'The license could not be verified.');
  }
  if (issuer && normIssuer(claims.iss) !== normIssuer(issuer)) {
    throw new LicenseFileError('wrong_issuer', 'This license was not issued by the expected issuer.');
  }
  // Licenses name the Docsecure product they are for; older licenses (issued
  // before products existed) carry none and are EDMS licenses.
  if (product && claims.product && String(claims.product).toLowerCase() !== product) {
    throw new LicenseFileError('wrong_product', `This license is for ${claims.productName || claims.product}, not Docsecure EDMS.`);
  }
  const nowMs = now instanceof Date ? now.getTime() : Number(now);
  if (!claims.exp || !claims.jti || !claims.companyCode) throw new LicenseFileError('malformed', 'The license is missing required details.');
  if (!allowExpired && claims.exp * 1000 <= nowMs) throw new LicenseFileError('expired', 'This license has expired.');
  if (claims.nbf && claims.nbf * 1000 > nowMs + 5 * 60 * 1000) throw new LicenseFileError('not_yet_valid', 'This license is not valid yet.');
  return toTerms(claims);
}

function toTerms(claims) {
  const checkInHours = Number(claims.checkInHours) > 0 ? Number(claims.checkInHours) : DEFAULT_CHECK_IN_HOURS;
  const graceDays = Number(claims.graceDays) >= 0 && claims.graceDays != null ? Number(claims.graceDays) : DEFAULT_GRACE_DAYS;
  return {
    licenseKey: claims.jti,
    product: claims.product || PRODUCT_CODE,
    companyCode: claims.companyCode,
    companyName: claims.companyName || claims.companyCode,
    licenseType: claims.licenseType,
    maxUsers: claims.maxUsers ?? null,
    storageQuotaBytes: claims.storageQuotaBytes ?? null,
    enabledModules: Array.isArray(claims.enabledModules) ? claims.enabledModules : [],
    checkInHours,
    graceDays,
    issuedAtMs: (claims.iat || 0) * 1000,
    expiresAtMs: claims.exp * 1000,
  };
}

/** extractToken + verifyToken. Returns { token, terms }. */
function parseAndVerify(input, opts) {
  const token = extractToken(input);
  return { token, terms: verifyToken(token, opts) };
}

module.exports = { BEGIN, END, PRODUCT_CODE, LicenseFileError, extractToken, verifyToken, parseAndVerify, DEFAULT_CHECK_IN_HOURS, DEFAULT_GRACE_DAYS };
