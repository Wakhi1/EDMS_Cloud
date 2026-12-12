/**
 * test/checklistFileName.test.js — run with:  npm test   (node --test)
 * Standard file names for client checklist uploads (utils/checklistFileName.js).
 */
const { test, describe } = require('node:test');
const assert = require('node:assert/strict');

const naming = require('../utils/checklistFileName');

const ctx = { clientName: 'Beketela Investment', clientCode: '2232', documentType: 'Form J', checklistType: 'Company', itemNo: 3, date: new Date(2026, 11, 12) };

describe('buildBaseName', () => {
  test('default pattern', () => {
    assert.equal(naming.buildBaseName(naming.DEFAULT_PATTERN, ctx), 'Beketela Investment_2232_Form J');
  });

  test('every token', () => {
    assert.equal(
      naming.buildBaseName('{item_no}-{checklist_type}_{client_code}_{document_type}_{date}', ctx),
      '03-Company_2232_Form J_20261212'
    );
  });

  test('an empty client code leaves no doubled separator', () => {
    assert.equal(naming.buildBaseName(naming.DEFAULT_PATTERN, { ...ctx, clientCode: '' }), 'Beketela Investment_Form J');
    assert.equal(naming.buildBaseName('{client_code}_{document_type}', { ...ctx, clientCode: null }), 'Form J');
  });

  test('sanitizing replaces illegal characters, keeps spaces and underscores', () => {
    const c = { ...ctx, documentType: 'Resolution: "Open" Account?' };
    assert.equal(naming.buildBaseName(naming.DEFAULT_PATTERN, c), 'Beketela Investment_2232_Resolution-Open- Account');
    assert.equal(naming.buildBaseName(naming.DEFAULT_PATTERN, c, { sanitize: false }), 'Beketela Investment_2232_Resolution: "Open" Account?');
  });

  test('path separators are replaced even without sanitizing', () => {
    const c = { ...ctx, documentType: 'ID/Passport\\Copy' };
    assert.equal(naming.buildBaseName(naming.DEFAULT_PATTERN, c, { sanitize: false }), 'Beketela Investment_2232_ID-Passport-Copy');
  });

  test('never empty', () => {
    assert.equal(naming.buildBaseName('{client_code}', { clientCode: '' }), 'document');
  });
});

describe('finalFileName', () => {
  test('keeps the real extension whether or not it was typed', () => {
    assert.equal(naming.finalFileName('My name', '.pdf'), 'My name.pdf');
    assert.equal(naming.finalFileName('My name.pdf', '.pdf'), 'My name.pdf');
    assert.equal(naming.finalFileName('My name.docx', '.pdf'), 'My name.docx.pdf');
  });

  test('trims trailing dots and spaces', () => {
    assert.equal(naming.finalFileName('Name. . ', '.png'), 'Name.png');
  });
});

describe('extensionOf / validatePattern', () => {
  test('extension lower-cased', () => {
    assert.equal(naming.extensionOf('Scan.PDF'), '.pdf');
    assert.equal(naming.extensionOf('noext'), '');
  });

  test('patterns', () => {
    assert.equal(naming.validatePattern(naming.DEFAULT_PATTERN), null);
    assert.match(naming.validatePattern('plain'), /at least one token/);
    assert.match(naming.validatePattern('{client_name}_{nope}'), /Unknown token/);
    assert.match(naming.validatePattern(''), /empty/);
  });
});
