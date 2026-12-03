#!/usr/bin/env node
/**
 * local-agent/start.js
 * One launcher for both local tools — double-click start.bat, or run
 * `node start.js`. Runs the watched-folder agent (agent.js) and/or the
 * scan bridge (scan-bridge.js) in this one window, restarts either if it
 * stops unexpectedly, and stops both on Ctrl+C or when the window closes.
 *
 * Which ones run is set in .env:
 *   RUN_AGENT=true         watched-folder agent
 *   RUN_SCAN_BRIDGE=true   scan bridge
 * or for one run only: `node start.js --agent` / `node start.js --bridge`
 * (start-agent.bat / start-scan-bridge.bat do the same).
 */
const fs = require('fs');
const path = require('path');
const { spawn } = require('child_process');

const RESTART_DELAY_MS = 10 * 1000;

function loadDotEnv(file) {
  try {
    for (const line of fs.readFileSync(file, 'utf8').split(/\r?\n/)) {
      const trimmed = line.trim();
      if (!trimmed || trimmed.startsWith('#')) continue; // eslint-disable-line no-continue
      const eq = trimmed.indexOf('=');
      if (eq === -1) continue; // eslint-disable-line no-continue
      const key = trimmed.slice(0, eq).trim();
      if (!(key in process.env)) process.env[key] = trimmed.slice(eq + 1).trim().replace(/^"(.*)"$/, '$1');
    }
  } catch {
    // No .env — the tools themselves will say what's missing.
  }
}

/** true unless the .env value is an explicit no. Missing means yes. */
function enabled(name) {
  return !/^(false|no|off|0)$/i.test((process.env[name] || '').trim());
}

loadDotEnv(path.join(__dirname, '.env'));

const args = process.argv.slice(2);
const onlyAgent = args.includes('--agent');
const onlyBridge = args.includes('--bridge');
const tools = [
  { name: 'agent ', label: 'Watched-folder agent', script: 'agent.js', on: onlyAgent || onlyBridge ? onlyAgent : enabled('RUN_AGENT') },
  { name: 'bridge', label: 'Scan bridge', script: 'scan-bridge.js', on: onlyAgent || onlyBridge ? onlyBridge : enabled('RUN_SCAN_BRIDGE') },
];

const running = tools.filter((t) => t.on);
console.log('EDMS local tools');
for (const t of tools) console.log(`  ${t.on ? '[on] ' : '[off]'} ${t.label}`);
if (running.length === 0) {
  console.log('\nNothing to start: both are switched off. Set RUN_AGENT=true and/or RUN_SCAN_BRIDGE=true in .env.');
  process.exit(1);
}
console.log('\nClose this window or press Ctrl+C to stop.\n');

let stopping = false;
const children = new Set();

/** Prefix each line of a child's output with its name, so both can share one window. */
function pipe(stream, prefix, out) {
  let buffered = '';
  stream.on('data', (chunk) => {
    buffered += chunk;
    const lines = buffered.split(/\r?\n/);
    buffered = lines.pop();
    for (const line of lines) out.write(`${prefix} ${line}\n`);
  });
}

function launch(tool) {
  const child = spawn(process.execPath, [path.join(__dirname, tool.script)], { cwd: __dirname, windowsHide: true });
  children.add(child);
  pipe(child.stdout, `[${tool.name}]`, process.stdout);
  pipe(child.stderr, `[${tool.name}]`, process.stderr);
  child.on('exit', (code) => {
    children.delete(child);
    if (stopping) return;
    console.error(`[${tool.name}] stopped (exit code ${code}) — restarting in ${RESTART_DELAY_MS / 1000}s...`);
    setTimeout(() => { if (!stopping) launch(tool); }, RESTART_DELAY_MS);
  });
}

function stopAll() {
  if (stopping) return;
  stopping = true;
  console.log('\nStopping...');
  for (const child of children) child.kill();
  setTimeout(() => process.exit(0), 3000).unref();
  const check = setInterval(() => { if (children.size === 0) { clearInterval(check); process.exit(0); } }, 100);
}
process.on('SIGINT', stopAll);
process.on('SIGTERM', stopAll);
process.on('SIGHUP', stopAll); // window closed

for (const tool of running) launch(tool);
