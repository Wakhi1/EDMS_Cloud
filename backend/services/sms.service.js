/**
 * services/sms.service.js
 * SMS delivery for SMS-based MFA and critical alerts, through whichever
 * gateway the 'sms' integration's config_json.provider names (Integrations
 * → SMS Gateway):
 *
 *   vonage  -> Vonage (formerly Nexmo) SMS API. API key/secret are env-only
 *              (VONAGE_API_KEY / VONAGE_API_SECRET); config.from is the
 *              sender ID.
 *   httpsms -> httpSMS (https://httpsms.com), which sends through an Android
 *              phone running the httpSMS app. config.httpsmsApiKey (editable
 *              in Integrations, blank keeps the saved one) or HTTPSMS_API_KEY;
 *              config.httpsmsFrom (or HTTPSMS_FROM) is that phone's number.
 *
 * Adding another gateway means adding one entry to PROVIDERS below.
 */
const logger = require('../config/logger');
const { getIntegrationConfig } = require('../utils/integrationConfig');

const VONAGE_SMS_ENDPOINT = 'https://rest.nexmo.com/sms/json';
const VONAGE_BALANCE_ENDPOINT = 'https://rest.nexmo.com/account/get-balance';
const HTTPSMS_BASE_URL = 'https://api.httpsms.com/v1';

// + followed by 8-15 digits (E.164). Gates SMS MFA to users whose phone
// number is actually usable, rather than attempting delivery to garbage.
const E164_RE = /^\+[1-9]\d{7,14}$/;

function isValidE164(phone) {
  return typeof phone === 'string' && E164_RE.test(phone);
}

const vonage = {
  label: 'Vonage',
  missingConfig() {
    return process.env.VONAGE_API_KEY && process.env.VONAGE_API_SECRET ? null : 'VONAGE_API_KEY / VONAGE_API_SECRET are not set in the environment';
  },
  async send(config, toE164, body) {
    const params = new URLSearchParams({
      api_key: process.env.VONAGE_API_KEY,
      api_secret: process.env.VONAGE_API_SECRET,
      to: toE164.replace('+', ''),
      from: config.from || process.env.VONAGE_FROM || 'PSPFEDMS',
      text: body,
    });
    const response = await fetch(VONAGE_SMS_ENDPOINT, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: params,
    });
    const data = await response.json();
    const message = data.messages && data.messages[0];
    if (!message || message.status !== '0') {
      throw new Error(message ? message['error-text'] : 'Unknown Vonage error');
    }
    return { messageId: message['message-id'] };
  },
  async test() {
    const params = new URLSearchParams({ api_key: process.env.VONAGE_API_KEY, api_secret: process.env.VONAGE_API_SECRET });
    const response = await fetch(`${VONAGE_BALANCE_ENDPOINT}?${params}`);
    const data = await response.json();
    if (typeof data.value === 'number') return { ok: true, message: `Connected to Vonage — account balance €${data.value.toFixed(2)}` };
    return { ok: false, message: data['error-code-label'] || 'Vonage rejected the API key/secret' };
  },
};

function httpsmsKey(config) {
  return config.httpsmsApiKey || process.env.HTTPSMS_API_KEY || null;
}

function httpsmsFrom(config) {
  return config.httpsmsFrom || process.env.HTTPSMS_FROM || null;
}

/** httpSMS JSON call; its errors come back as { status: 'error', message }. */
async function httpsmsRequest(config, path, options = {}) {
  const response = await fetch(`${HTTPSMS_BASE_URL}${path}`, {
    ...options,
    headers: { 'x-api-key': httpsmsKey(config), Accept: 'application/json', ...(options.body ? { 'Content-Type': 'application/json' } : {}) },
  });
  const data = await response.json().catch(() => null);
  if (!response.ok || (data && data.status === 'error')) {
    const detail = data && data.message ? data.message : `HTTP ${response.status}`;
    throw new Error(response.status === 401 ? 'httpSMS rejected the API key' : detail);
  }
  return data;
}

const httpsms = {
  label: 'httpSMS',
  missingConfig(config) {
    if (!httpsmsKey(config)) return 'No httpSMS API key — paste it in Integrations → SMS Gateway (or set HTTPSMS_API_KEY)';
    if (!isValidE164(httpsmsFrom(config))) return 'No sending phone number — enter the number of the phone running the httpSMS app, e.g. +26876123456';
    return null;
  },
  async send(config, toE164, body) {
    const data = await httpsmsRequest(config, '/messages/send', {
      method: 'POST',
      body: JSON.stringify({ from: httpsmsFrom(config), to: toE164, content: body }),
    });
    // Accepted = queued for the phone to send; delivery itself is asynchronous.
    return { messageId: data && data.data ? data.data.id : null, status: data && data.data ? data.data.status : null };
  },
  async test(config) {
    const data = await httpsmsRequest(config, '/phones?limit=100');
    const numbers = (data && Array.isArray(data.data) ? data.data : []).map((p) => p.phone_number);
    const from = httpsmsFrom(config);
    if (!numbers.includes(from)) {
      return {
        ok: false,
        message: numbers.length
          ? `API key works, but ${from} isn't one of this account's phones (${numbers.join(', ')})`
          : 'API key works, but no phone is registered — install the httpSMS app on the sending phone and sign in',
      };
    }
    return { ok: true, message: `Connected to httpSMS — sending from ${from}` };
  },
};

const PROVIDERS = { vonage, httpsms };

async function activeProvider() {
  const config = await getIntegrationConfig('sms');
  const id = PROVIDERS[config.provider] ? config.provider : 'vonage';
  return { id, provider: PROVIDERS[id], config };
}

async function isConfigured() {
  const { provider, config } = await activeProvider();
  return !provider.missingConfig(config);
}

async function sendSms(toE164, body) {
  if (!isValidE164(toE164)) {
    logger.warn('SMS not sent — phone number is not in E.164 format', { to: toE164 });
    throw new Error('Recipient phone number is not in a valid international (E.164) format');
  }
  const { id, provider, config } = await activeProvider();
  const missing = provider.missingConfig(config);
  if (missing) {
    logger.warn(`SMS not sent — ${provider.label} not configured`, { to: toE164, reason: missing });
    return { skipped: true };
  }

  try {
    const result = await provider.send(config, toE164, body);
    logger.info('SMS sent', { provider: id, to: toE164, ...result });
    return result;
  } catch (err) {
    logger.error('SMS send failed', { provider: id, to: toE164, error: err.message });
    throw new Error(`SMS delivery failed: ${err.message}`);
  }
}

const sendMfaOtpSms = (toE164, code) =>
  sendSms(toE164, `PSPF EDMS verification code: ${code}. Expires in 5 minutes.`);

/**
 * Integration "test" tester (see routes/integrations.routes.js testerFor) —
 * checks the active provider's credentials without sending an SMS.
 */
async function testConnection() {
  const { provider, config } = await activeProvider();
  const missing = provider.missingConfig(config);
  if (missing) return { ok: false, message: missing };
  try {
    return await provider.test(config);
  } catch (err) {
    return { ok: false, message: err.message };
  }
}

module.exports = { sendSms, sendMfaOtpSms, isValidE164, isConfigured, testConnection, PROVIDERS };
