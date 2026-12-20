// Browser test: two real Chromium pages join one server through tools/serve.py (static page and
// WebSocket on ONE port). Alice has opened the fog gate, Bob has not.
// Run:  GODOT=/path/to/godot node game/tests/web/web_test.mjs   (needs game/export/web built, Chromium, Node 22+)
import { spawn } from 'node:child_process';
import { mkdirSync, writeFileSync, rmSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const here = path.dirname(fileURLToPath(import.meta.url));
const game = path.resolve(here, '../..');
const tmp = process.env.TEST_TMP || '/tmp/opencode/web-test';
const shots = process.env.SHOTS || path.join(tmp, 'shots');
const PORT = 19400, CDP = 9444;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let failed = 0;
const ok = (cond, name, detail = '') => { if (!cond) failed++; console.log(`${cond ? 'PASS' : 'FAIL'} ${name} ${cond ? '' : detail}`); };

rmSync(tmp, { recursive: true, force: true });
mkdirSync(shots, { recursive: true });
const ALICE = 'webtest-alice-000000000001', BOB = 'webtest-bob-00000000000002';
const rec = (name, done) => ({ name, color: 0, os: 'linux', hat: '', done, steps: {}, challenge_ok: {}, parts: {}, fireflies: [], acorns: [], pos: [], last_seen: 0 });
writeFileSync(path.join(tmp, 'progress.json'), JSON.stringify({ version: 1, players: { [ALICE]: rec('Alice', { welcome: true, opencode: true }) } }));

const server = spawn('python3', ['-I', path.join(game, 'tools/serve.py'), '--port', String(PORT), '--save', path.join(tmp, 'progress.json')], { stdio: 'inherit', env: process.env });
const chrome = spawn('/usr/bin/chromium', ['--headless=new', '--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist',
  `--remote-debugging-port=${CDP}`, `--user-data-dir=${path.join(tmp, 'chrome')}`, '--window-size=1280,720', 'about:blank'], { stdio: 'ignore' });
const cleanup = () => { server.kill(); chrome.kill(); };
process.on('exit', cleanup);

await sleep(3500);
const version = await (await fetch(`http://127.0.0.1:${CDP}/json/version`)).json();
const ws = new WebSocket(version.webSocketDebuggerUrl);
await new Promise((r) => (ws.onopen = r));
let nextId = 0; const pending = new Map(); const logs = [];
ws.onmessage = (m) => {
  const d = JSON.parse(m.data);
  if (d.id && pending.has(d.id)) pending.get(d.id)(d);
  else if (d.method === 'Runtime.consoleAPICalled' && ['error', 'warning'].includes(d.params.type)) logs.push(d.sessionId + ' ' + d.params.args.map((a) => a.value ?? a.description).join(' '));
  else if (d.method === 'Runtime.exceptionThrown') logs.push('EXC ' + JSON.stringify(d.params.exceptionDetails).slice(0, 300));
};
const send = (method, params = {}, sessionId) => new Promise((resolve, reject) => {
  const id = ++nextId; pending.set(id, (d) => (d.error ? reject(new Error(JSON.stringify(d.error))) : resolve(d.result)));
  ws.send(JSON.stringify({ id, method, params, sessionId }));
});

async function openPage(name, query) {
  const { browserContextId } = await send('Target.createBrowserContext');
  const { targetId } = await send('Target.createTarget', { url: 'about:blank', browserContextId });
  const { sessionId } = await send('Target.attachToTarget', { targetId, flatten: true });
  await send('Runtime.enable', {}, sessionId);
  await send('Emulation.setDeviceMetricsOverride', { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false }, sessionId);
  await send('Page.navigate', { url: `http://127.0.0.1:${PORT}/?${query}` }, sessionId);
  const page = {
    name, sessionId,
    state: async () => (await send('Runtime.evaluate', { expression: 'JSON.stringify(window.__grove || null)', returnByValue: true }, sessionId)).result.value,
    shot: async (file) => { const r = await send('Page.captureScreenshot', { format: 'png' }, sessionId); writeFileSync(path.join(shots, file), Buffer.from(r.data, 'base64')); },
    key: (type, code, key, vk, text) => send('Input.dispatchKeyEvent', { type, code, key, windowsVirtualKeyCode: vk, text }, sessionId),
  };
  return page;
}
const KEYS = { right: ['KeyD', 'd', 68], left: ['KeyA', 'a', 65], up: ['KeyW', 'w', 87], down: ['KeyS', 's', 83] };
async function hold(page, dirs) {
  for (const [k, v] of Object.entries(KEYS)) await page.key(dirs.includes(k) ? 'rawKeyDown' : 'keyUp', v[0], v[1], v[2]);
}
const get = async (p) => JSON.parse((await p.state()) || 'null');
async function until(fn, ms, label) { const t0 = Date.now(); while (Date.now() - t0 < ms) { const v = await fn(); if (v) return v; await sleep(250); } throw new Error('timeout: ' + label); }

// Walk towards a tile centre using real key presses, as a player would.
async function walkTo(page, tx, ty, ms = 80000) {
  const tgt = { x: tx * 32 + 16, y: ty * 32 + 16 };
  const t0 = Date.now(); let still = 0, last = await get(page);
  while (Date.now() - t0 < ms) {
    const s = await get(page); const dx = tgt.x - s.x, dy = tgt.y - s.y;
    if (Math.hypot(dx, dy) < 16 || (Math.abs(dx) < 40 && Math.abs(dy) < 16)) { await hold(page, []); return { reached: true, s }; }
    const dirs = []; if (dx > 10) dirs.push('right'); if (dx < -10) dirs.push('left'); if (dy > 10) dirs.push('down'); if (dy < -10) dirs.push('up');
    await hold(page, dirs); await sleep(120);
    still = Math.hypot(s.x - last.x, s.y - last.y) < 1 ? still + 120 : 0; last = s;
    if (still > 3500) { await hold(page, []); return { reached: false, s }; }
  }
  await hold(page, []); return { reached: false, s: await get(page) };
}

try {
  const alice = await openPage('alice', `name=Alice&autojoin=1&id=${ALICE}&color=1`);
  const bob = await openPage('bob', `name=Bob&autojoin=1&id=${BOB}&color=4`);
  const a0 = await until(async () => { const s = await get(alice); return s && s.id > 0 && s.players >= 2 ? s : null; }, 90000, 'alice joined with 2 players');
  const b0 = await until(async () => { const s = await get(bob); return s && s.id > 0 && s.players >= 2 ? s : null; }, 90000, 'bob joined with 2 players');
  ok(true, 'two browser clients joined the same server', JSON.stringify([a0.names, b0.names]));
  ok(a0.names.includes('Bob') && b0.names.includes('Alice'), 'each browser sees the other player in the roster', JSON.stringify([a0.names, b0.names]));
  ok(a0.done.includes('opencode') && !b0.done.includes('opencode'), 'progress is per player (Alice has the lantern, Bob does not)');
  await alice.shot('web_alice_start.png'); await bob.shot('web_bob_start.png');

  // Both walk to the fog gate at the same time.
  const [ra, rb] = await Promise.all([walkTo(alice, 27, 33), walkTo(bob, 27, 33)]);
  ok(ra.reached && rb.reached, 'both reach the fog gate', JSON.stringify([ra.s, rb.s]));
  const [pa, pb] = await Promise.all([walkTo(alice, 36, 33, 60000), walkTo(bob, 36, 33, 25000)]);
  ok(pa.reached && pa.s.x > 1100, 'Alice walks through the fog gate in the browser', JSON.stringify(pa.s));
  ok(!pb.reached && pb.s.x < 920 && pb.s.server_x < 920, 'Bob is stopped at the same gate in the browser', JSON.stringify(pb.s));
  await alice.shot('web_alice_past_gate.png'); await bob.shot('web_bob_blocked.png');
  // Bob tries harder for a few seconds. Still no.
  await hold(bob, ['right']); await sleep(4000); await hold(bob, []);
  const bobAfter = await get(bob);
  ok(bobAfter.x < 920 && bobAfter.server_x < 920, 'Bob still cannot pass after holding the key', JSON.stringify(bobAfter));
  // Social: chat and an emote from Alice appear on Bob's screen.
  await alice.key('rawKeyDown', 'Enter', 'Enter', 13); await alice.key('keyUp', 'Enter', 'Enter', 13);
  for (const ch of 'Hello from the browser!') await alice.key('char', '', ch, ch.charCodeAt(0), ch);
  await alice.key('rawKeyDown', 'Enter', 'Enter', 13); await alice.key('keyUp', 'Enter', 'Enter', 13);
  await alice.key('rawKeyDown', 'Digit1', '1', 49); await alice.key('keyUp', 'Digit1', '1', 49);
  await walkTo(bob, 27, 33, 8000);
  await alice.shot('web_alice_chat.png'); await bob.shot('web_bob_sees_alice.png');
  console.log('ALL CONSOLE:', JSON.stringify(logs.slice(0, 20)));
  const errors = logs.filter((l) => /error|exception|render target/i.test(l));
  ok(errors.length === 0, 'no console errors in either page', errors.slice(0, 5).join(' | '));
} catch (e) {
  failed++; console.log('FAIL exception', e.message);
}
console.log(failed ? `\n${failed} failed` : '\nall web checks passed');
console.log('screenshots in', shots);
cleanup();
process.exit(failed ? 1 : 0);
