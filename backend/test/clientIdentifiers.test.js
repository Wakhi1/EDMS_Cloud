const test = require('node:test');
const assert = require('node:assert');

process.env.MASTER_KEK_BASE64 = process.env.MASTER_KEK_BASE64 || Buffer.alloc(32).toString('base64');
const { normalize } = require('../services/clientProfile.service');

test('text identifiers ignore case, spaces and punctuation', () => {
  assert.strictEqual(normalize('12-345 678/a'), '12345678A');
  assert.strictEqual(normalize(' ab.12 '), normalize('AB12'));
});

test('phone numbers compare on the national number', () => {
  assert.strictEqual(normalize('+258 84 123 4567', 'phone'), normalize('084-123-4567', 'phone'));
  assert.strictEqual(normalize('841234567', 'phone'), '841234567');
});

test('emails compare case-insensitively', () => {
  assert.strictEqual(normalize(' John@Example.COM ', 'email'), 'john@example.com');
});

test('empty values normalise to empty', () => {
  assert.strictEqual(normalize(null), '');
  assert.strictEqual(normalize('  - ', 'text'), '');
});
