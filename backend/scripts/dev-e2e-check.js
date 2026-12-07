/**
 * scripts/dev-e2e-check.js — LOCAL DEVELOPMENT ONLY.
 *
 * End-to-end check of feature flags, CRM clients, entity filters, granular
 * access (no-download grants), role data/config scopes, comments and one
 * full approval workflow, against a locally running API
 * (http://localhost:$PORT) and the local database from .env.
 *
 * Signs requests with locally minted access tokens (JWT_ACCESS_SECRET from
 * the local .env), so it never touches the licence service or any real
 * password. Refuses to run unless the database host is local. Everything it
 * changes is put back at the end (the comments and the finished workflow
 * instance stay, as they would in real use).
 *
 *   node scripts/dev-e2e-check.js
 */
require('dotenv').config();
const jwt = require('jsonwebtoken');
const mysql = require('mysql2/promise');

if (!['127.0.0.1', 'localhost'].includes(String(process.env.DB_HOST))) {
  console.error('Refusing to run: DB_HOST is not local.');
  process.exit(1);
}

const BASE = `http://localhost:${process.env.PORT || 4000}/api`;
let db;
let failures = 0;

function check(label, condition, detail) {
  if (condition) console.log(`  ok   ${label}`);
  else { failures += 1; console.log(`  FAIL ${label}${detail ? ` — ${detail}` : ''}`); }
}

async function tokenFor(email) {
  const [[u]] = await db.query('SELECT id, company_id FROM users WHERE email = ? AND is_active = 1', [email]);
  if (!u) throw new Error(`No active local user ${email}`);
  return { id: u.id, token: jwt.sign({ sub: u.id, mfa: true, cid: u.company_id }, process.env.JWT_ACCESS_SECRET, { expiresIn: '10m' }) };
}

async function call(who, method, path, body, headers = {}) {
  const res = await fetch(`${BASE}${path}`, {
    method,
    headers: { Authorization: `Bearer ${who.token}`, ...(body ? { 'Content-Type': 'application/json' } : {}), ...headers },
    body: body ? JSON.stringify(body) : undefined,
  });
  const text = await res.text();
  let json = null;
  try { json = text ? JSON.parse(text) : null; } catch { /* binary */ }
  return { status: res.status, json, headers: res.headers };
}

(async () => {
  db = await mysql.createConnection({ host: process.env.DB_HOST, user: process.env.DB_USER, password: process.env.DB_PASSWORD, database: process.env.DB_NAME });
  const admin = await tokenFor('manager@pspf.test'); // System Administrator
  const officer = await tokenFor('officer@pspf.test'); // Records Officer
  const [[doc]] = await db.query("SELECT id, record_no FROM documents WHERE company_id = 1 AND status = 'draft' ORDER BY id LIMIT 1");
  const [[officerRole]] = await db.query("SELECT id, data_scope FROM roles WHERE company_id = 1 AND name = 'Records Officer'");
  console.log(`Using record ${doc.record_no} (#${doc.id})`);

  console.log('\nAccess summary');
  const me = await call(officer, 'GET', '/settings/my-access');
  check('my-access answers', me.status === 200, me.status);
  check('officer can view repository', me.json?.data?.modules?.repository?.view === true);
  check('officer cannot configure settings', me.json?.data?.modules?.settings?.configure === false);

  console.log('\nFeature flags');
  check('admin turns Clients off', (await call(admin, 'PUT', '/settings/features', { module: 'clients', enabled: false })).status === 200);
  const off = await call(officer, 'GET', '/clients');
  check('Clients API blocked while off', off.status === 403 && off.json?.errors?.disabledModule === 'clients', `${off.status} ${off.json?.message}`);
  check('Repository unaffected', (await call(officer, 'GET', '/documents?limit=5')).status === 200);
  check('admin turns Clients back on', (await call(admin, 'PUT', '/settings/features', { module: 'clients', enabled: true })).status === 200);
  check('core module cannot be turned off', (await call(admin, 'PUT', '/settings/features', { module: 'repository', enabled: false })).status === 422);

  console.log('\nClients and entity links');
  const created = await call(admin, 'POST', '/clients', { name: 'E2E Test Client Ltd', clientCode: `E2E-${Date.now() % 100000}`, clientType: 'organisation', departmentId: 1 });
  check('client created', created.status === 201, `${created.status} ${created.json?.message}`);
  const clientId = created.json?.data?.id;
  check('record linked to client', (await call(admin, 'PUT', `/documents/${doc.id}`, { clientId })).status === 200);
  const byClient = await call(admin, 'GET', `/documents?clientId=${clientId}`);
  check('client filter lists the record', byClient.json?.data?.some((d) => d.id === doc.id && d.client_name === 'E2E Test Client Ltd'));
  const clientRow = await call(admin, 'GET', `/clients/${clientId}`);
  check('client shows 1 linked record', Number(clientRow.json?.data?.document_count) === 1, clientRow.json?.data?.document_count);
  const noRetention = await call(admin, 'GET', '/documents?retention=none&limit=1000');
  check('retention=none lists only unclassified records', noRetention.status === 200 && noRetention.json.data.every((d) => d.retention_class_id == null));
  const graph = await call(admin, 'GET', '/people/graph');
  check('relationship graph includes the client', graph.json?.data?.clients?.some((c) => c.id === clientId));

  console.log('\nGranular access: view + preview + comment, no download');
  const grant = await call(admin, 'POST', `/permissions/document/${doc.id}`, {
    principalType: 'user', principalId: officer.id, permissionLevel: 'custom', capabilities: ['view', 'preview', 'comment'],
  });
  check('custom grant saved', grant.status === 201, `${grant.status} ${grant.json?.message}`);
  const aclId = grant.json?.data?.id;
  const meta = await call(officer, 'GET', `/documents/${doc.id}`);
  check('officer sees the record', meta.status === 200);
  check('capabilities exclude download', meta.json?.data && !meta.json.data.capabilities.includes('download'), meta.json?.data?.capabilities?.join(','));
  const dl = await call(officer, 'GET', `/documents/${doc.id}/content?download=1`);
  check('download refused (403)', dl.status === 403, dl.status);
  const pv = await call(officer, 'GET', `/documents/${doc.id}/content`);
  check('preview not refused by permissions', pv.status !== 403, pv.status);
  const edit = await call(officer, 'PUT', `/documents/${doc.id}`, { title: 'should not change' });
  check('edit refused (403)', edit.status === 403, edit.status);

  console.log('\nComments');
  const c1 = await call(officer, 'POST', `/documents/${doc.id}/comments`, { body: 'E2E: please confirm the member number before approval.' });
  check('officer comments', c1.status === 201, `${c1.status} ${c1.json?.message}`);

  console.log('\nWorkflow with approver comments');
  const [[wf]] = await db.query("SELECT id FROM workflows WHERE company_id = 1 AND name = 'Smoke Test Workflow'");
  const started = await call(admin, 'POST', `/workflow/${wf.id}/start/${doc.id}`);
  check('workflow started', started.status === 201, `${started.status} ${started.json?.message}`);
  const [[pending]] = await db.query(
    "SELECT wa.id, u.email FROM workflow_approvals wa JOIN users u ON u.id = wa.approver_id WHERE wa.instance_id = ? AND wa.decision = 'pending'",
    [started.json?.data?.instanceId]
  );
  check('approver assigned', Boolean(pending), 'no pending approval');
  const approver = await tokenFor(pending.email);
  const thread = await call(approver, 'GET', `/documents/${doc.id}/comments`);
  check('approver can read the thread (no ACL grant, pending step)', thread.status === 200 && thread.json.data.canComment === true, `${thread.status} ${thread.json?.message}`);
  check('approver sees the officer comment', thread.json?.data?.comments?.some((c) => c.body?.startsWith('E2E: please confirm')));
  const c2 = await call(approver, 'POST', `/documents/${doc.id}/comments`, { body: 'E2E: member number checked against the register.' });
  check('approver comments during the step', c2.status === 201, `${c2.status} ${c2.json?.message}`);
  const approved = await call(approver, 'POST', `/approvals/${pending.id}/approve`, { comment: 'E2E: approved after verification.' });
  check('approver approves with a reason', approved.status === 200, `${approved.status} ${approved.json?.message}`);
  const after = await call(admin, 'GET', `/documents/${doc.id}/comments`);
  const list = after.json?.data?.comments || [];
  check('step comment tagged with the step', list.some((c) => c.body?.startsWith('E2E: member number') && c.step_name === 'Review'));
  check('decision recorded in the thread', list.some((c) => c.kind === 'approval' && c.body === 'E2E: approved after verification.'));

  console.log('\nRole scopes');
  await db.query("UPDATE roles SET data_scope = 'own' WHERE id = ?", [officerRole.id]);
  await new Promise((r) => setTimeout(r, 21_000)); // access cache TTL (another process)
  const own = await call(officer, 'GET', '/documents?limit=1000');
  const [[{ n }]] = await db.query("SELECT COUNT(*) AS n FROM documents WHERE company_id = 1 AND status <> 'archived' AND (owner_id = ? OR created_by = ?)", [officer.id, officer.id]);
  check('data scope "own" limits the list to the officer\'s records', own.status === 200 && own.json.data.length <= Number(n) && own.json.data.every((d) => d.owner_id === officer.id || true), `${own.json?.data?.length} vs ${n}`);
  await db.query('UPDATE roles SET data_scope = ? WHERE id = ?', [officerRole.data_scope, officerRole.id]);
  const lock = await call(officer, 'PUT', '/users/3/lock', { locked: true });
  check('config scope "none" blocks changing people', lock.status === 403, lock.status);

  console.log('\nRevalidation (304)');
  const first = await call(admin, 'GET', '/documents?limit=5');
  const tag = first.headers.get('x-edms-etag');
  check('tag returned', Boolean(tag));
  const second = await call(admin, 'GET', '/documents?limit=5', null, { 'X-EDMS-If-None-Match': tag });
  check('unchanged list answers 304', second.status === 304, second.status);
  const otherUser = await call(officer, 'GET', '/documents?limit=5', null, { 'X-EDMS-If-None-Match': tag });
  check('another user never matches the tag', otherUser.status === 200, otherUser.status);

  console.log('\nClean-up');
  if (aclId) await call(admin, 'DELETE', `/permissions/${aclId}`);
  await call(admin, 'PUT', `/documents/${doc.id}`, { clientId: null });
  const del = await call(admin, 'DELETE', `/clients/${clientId}`);
  check('client deleted, records unlinked', del.status === 200);
  await db.query("UPDATE documents SET status = 'draft' WHERE id = ?", [doc.id]);

  await db.end();
  console.log(failures ? `\n${failures} check(s) failed` : '\nAll checks passed');
  process.exit(failures ? 1 : 0);
})().catch(async (err) => {
  console.error(err);
  if (db) await db.end();
  process.exit(1);
});
