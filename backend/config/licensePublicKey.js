/**
 * config/licensePublicKey.js
 * Docsecure's license-signing PUBLIC key (RSA 2048, RS256). It is not a
 * secret: it can only verify licenses, never create them. Built in so a
 * new server can install its first license file straight away — offline,
 * before anyone signs in — without LICENSE_SIGNING_PUBLIC_KEY_PEM in .env.
 * Setting that variable overrides this (e.g. after a key rotation).
 */
module.exports = `-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAjByuWgDCjWYJSHeIHHps
1EYfNHkFrQ0U/ejI6WS28b4BPuXFOe2iGgiKDSvjvFZEM+Qc5ghwvXe95jd0KO3W
kiScTrPnaEd7ZTn9B/y9C7rJnzpE3ci+6ySzx8fr1XcnZ3tO5AJUDpYC493XkRA3
sqxFhJIKsEcwRlKWOewlMRUmqMYr6nP4wFbOPzzrLxM1F11pRAaFbxfUDiquof1V
iyATcjJ+w0fjvwLmX17xHiqWSmUX7pMn2UMOz2jskZjFriW8EQitzjyV4AMxQt1X
+O3OVtlvzCYi85J0jOh7HmLBaNATKare/ROwABIK6n+JsAZhEoB2HlmRYCEGj41a
YQIDAQAB
-----END PUBLIC KEY-----
`;
