/**
 * scripts/create-admin.js
 * Creates the first System Administrator on a fresh database — or, if that
 * email already exists, resets its password and unlocks it (account
 * recovery). The production database ships without any users, so this is
 * how the first sign-in is created; never put a password in an SQL file.
 *
 *   node scripts/create-admin.js --email admin@example.org --name "Jane Dlamini"
 *   node scripts/create-admin.js --email admin@example.org --name "Jane Dlamini" --password "<at least 12 characters>"
 *
 * Or set ADMIN_EMAIL / ADMIN_NAME / ADMIN_PASSWORD in the environment (for
 * cPanel's "Run JS script", which can't pass arguments).
 *
 * Without a password, a strong one is generated and printed once — copy it,
 * sign in, and change it. System Administrators must set up an
 * authenticator app (MFA) at first sign-in.
 */
require('dotenv').config();
const crypto = require('crypto');
const bcrypt = require('bcryptjs');
const { pool } = require('../config/db');
const { HOME_COMPANY_ID } = require('../services/license.service');

function arg(name) {
  const i = process.argv.indexOf(`--${name}`);
  return i > -1 ? process.argv[i + 1] : undefined;
}

function generatePassword() {
  // 18 characters from an unambiguous alphabet, plus one of each class.
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';
  let out = '';
  for (let i = 0; i < 15; i += 1) out += alphabet[crypto.randomInt(alphabet.length)];
  return `${out}-${crypto.randomInt(10)}${'!@#$%'[crypto.randomInt(5)]}`;
}

async function run() {
  const email = (arg('email') || process.env.ADMIN_EMAIL || '').trim().toLowerCase();
  const name = (arg('name') || process.env.ADMIN_NAME || 'System Administrator').trim();
  let password = arg('password') || process.env.ADMIN_PASSWORD;
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new Error('Give the administrator\'s email: --email admin@example.org (or ADMIN_EMAIL)');
  }
  const generated = !password;
  if (generated) password = generatePassword();
  if (password.length < 12) throw new Error('The password must be at least 12 characters');

  const [[role]] = await pool.query(
    "SELECT id FROM roles WHERE company_id = ? AND name = 'System Administrator'",
    [HOME_COMPANY_ID]
  );
  if (!role) throw new Error('No "System Administrator" role — import database/pspf_edms_production.sql first');
  const [[dept]] = await pool.query("SELECT id FROM departments WHERE company_id = ? AND name = 'ICT'", [HOME_COMPANY_ID]);

  const hash = await bcrypt.hash(password, 12);
  const [[existing]] = await pool.query('SELECT id FROM users WHERE company_id = ? AND email = ?', [HOME_COMPANY_ID, email]);
  if (existing) {
    await pool.query(
      `UPDATE users SET password_hash = ?, password_changed_at = NOW(), role_id = ?, is_active = 1, is_locked = 0, failed_login_attempts = 0
       WHERE id = ?`,
      [hash, role.id, existing.id]
    );
    await pool.query('UPDATE user_sessions SET revoked_at = NOW() WHERE user_id = ? AND revoked_at IS NULL', [existing.id]);
    console.log(`Reset ${email}: System Administrator, unlocked, new password, all sessions signed out.`);
  } else {
    await pool.query(
      `INSERT INTO users (company_id, full_name, email, password_hash, role_id, department_id, is_active, password_changed_at)
       VALUES (?, ?, ?, ?, ?, ?, 1, NOW())`,
      [HOME_COMPANY_ID, name, email, hash, role.id, dept ? dept.id : null]
    );
    console.log(`Created System Administrator ${name} <${email}>.`);
  }
  if (generated) {
    console.log('\n  Initial password (shown once — copy it now, then change it after signing in):');
    console.log(`  ${password}\n`);
  }
  console.log('At first sign-in you will be asked to set up an authenticator app (MFA).');
  await pool.end();
}

run().catch(async (err) => {
  console.error(`create-admin: ${err.message}`);
  await pool.end().catch(() => {});
  process.exit(1);
});
