// End-to-end API test: boots the real server on a scratch data file and
// calls every endpoint the Flutter app uses, in the order the app does.
// Run with: npm test
'use strict';

const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { spawn } = require('child_process');
const fs = require('fs');
const os = require('os');
const path = require('path');

const PORT = 34567;
const BASE = `http://127.0.0.1:${PORT}`;
let server;
let dataFile;

async function call(method, route, body) {
  const res = await fetch(BASE + route, {
    method,
    headers: body ? { 'Content-Type': 'application/json' } : undefined,
    body: body ? JSON.stringify(body) : undefined,
  });
  return { status: res.status, json: await res.json() };
}

before(async () => {
  dataFile = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'currio-test-')), 'db.json');
  server = spawn(process.execPath, [path.join(__dirname, '..', 'server.js')], {
    env: { ...process.env, PORT: String(PORT), CURRIO_DATA_FILE: dataFile },
    stdio: 'pipe',
  });
  for (let i = 0; i < 50; i++) {
    try {
      const { status } = await call('GET', '/api/health');
      if (status === 200) return;
    } catch { /* not up yet */ }
    await new Promise((r) => setTimeout(r, 200));
  }
  throw new Error('server did not start');
});

after(() => {
  server.kill();
  fs.rmSync(path.dirname(dataFile), { recursive: true, force: true });
});

test('health reports a rates source', async () => {
  const { status, json } = await call('GET', '/api/health');
  assert.equal(status, 200);
  assert.equal(json.status, 'ok');
  assert.ok(['live', 'fallback'].includes(json.source));
});

test('currencies: the 13 app currencies with per-USD rates', async () => {
  const { status, json } = await call('GET', '/api/currencies');
  assert.equal(status, 200);
  assert.equal(json.length, 13);
  const bdt = json.find((c) => c.code === 'BDT');
  assert.equal(bdt.name, 'Bangladeshi Taka');
  assert.ok(bdt.perUsd > 50 && bdt.perUsd < 300);
});

test('rate matches the currencies ratio', async () => {
  const currencies = (await call('GET', '/api/currencies')).json;
  const perUsd = Object.fromEntries(currencies.map((c) => [c.code, c.perUsd]));
  const { json } = await call('GET', '/api/rate?from=EUR&to=BDT');
  assert.ok(Math.abs(json.rate - perUsd.BDT / perUsd.EUR) < 1e-9);
});

test('convert computes and saves to history', async () => {
  const beforeCount = (await call('GET', '/api/history')).json.length;
  const { status, json } = await call('GET', '/api/convert?from=USD&to=BDT&amount=100');
  assert.equal(status, 200);
  assert.ok(Math.abs(json.result - 100 * json.rate) < 1e-9);
  const history = (await call('GET', '/api/history')).json;
  assert.equal(history.length, beforeCount + 1);
  assert.equal(history[0].id, json.historyId);
});

test('history: add, star, filter, clear, restore keeps ids', async () => {
  const added = await call('POST', '/api/history', { from: 'GBP', to: 'BDT', amount: 10 });
  assert.equal(added.status, 201);
  const id = added.json.id;

  const starred = await call('PATCH', `/api/history/${id}`, { saved: true });
  assert.equal(starred.json.saved, true);

  const saved = await call('GET', '/api/history?filter=saved');
  assert.ok(saved.json.every((i) => i.saved));
  assert.ok(saved.json.some((i) => i.id === id));

  const snapshot = (await call('GET', '/api/history')).json;
  const cleared = await call('DELETE', '/api/history', {});
  assert.equal(cleared.json.cleared, snapshot.length);
  assert.equal((await call('GET', '/api/history')).json.length, 0);

  const restored = await call('POST', '/api/history/restore', { items: snapshot });
  assert.equal(restored.json.restored, snapshot.length);
  const afterRestore = (await call('GET', '/api/history')).json;
  assert.deepEqual(afterRestore.map((i) => i.id).sort(), snapshot.map((i) => i.id).sort());
});

test('favorites: seed, add, dedupe, remove', async () => {
  const seed = await call('GET', '/api/favorites');
  assert.deepEqual(seed.json[0], { from: 'USD', to: 'BDT' });
  await call('POST', '/api/favorites', { from: 'JPY', to: 'BDT' });
  await call('POST', '/api/favorites', { from: 'JPY', to: 'BDT' });
  let favorites = (await call('GET', '/api/favorites')).json;
  assert.equal(favorites.filter((f) => f.from === 'JPY').length, 1);
  await call('DELETE', '/api/favorites/JPY-BDT');
  favorites = (await call('GET', '/api/favorites')).json;
  assert.equal(favorites.some((f) => f.from === 'JPY'), false);
});

test('settings: read, patch, validation', async () => {
  const initial = await call('GET', '/api/settings');
  assert.equal(initial.json.defaultCurrency, 'USD');
  const patched = await call('PUT', '/api/settings', { decimalPlaces: 3, autoRefresh: false });
  assert.equal(patched.json.decimalPlaces, 3);
  assert.equal(patched.json.autoRefresh, false);
  assert.equal(patched.json.defaultCurrency, 'USD'); // untouched fields stay
  assert.equal((await call('PUT', '/api/settings', { decimalPlaces: 9 })).status, 400);
  await call('PUT', '/api/settings', { decimalPlaces: 2, autoRefresh: true });
});

test('alerts: seed, save, read back', async () => {
  const all = await call('GET', '/api/alerts');
  assert.equal(all.json['USD-BDT'].target, 123);
  await call('PUT', '/api/alerts/EUR-BDT', { target: 140.5, enabled: true });
  const one = await call('GET', '/api/alerts/EUR-BDT');
  assert.equal(one.json.target, 140.5);
  assert.equal((await call('GET', '/api/alerts/CHF-BDT')).status, 404);
});

test('recents: newest first, max 3, no duplicates', async () => {
  await call('POST', '/api/recent', { code: 'JPY' });
  await call('POST', '/api/recent', { code: 'USD' });
  const recents = (await call('GET', '/api/recent')).json;
  assert.deepEqual(recents, ['USD', 'JPY', 'BDT']);
});

test('trend: right number of points, ends at the current rate', async () => {
  const rate = (await call('GET', '/api/rate?from=USD&to=BDT')).json.rate;
  const { json } = await call('GET', '/api/trend?from=USD&to=BDT&range=1W');
  assert.equal(json.values.length, 7);
  assert.ok(Math.abs(json.values[6] - rate) < 1e-9);
  assert.ok(json.high >= json.average && json.average >= json.low);
  assert.equal((await call('GET', '/api/trend?from=USD&to=BDT&range=2W')).status, 400);
});

test('bad input is rejected, unknown routes 404', async () => {
  assert.equal((await call('GET', '/api/rate?from=XXX&to=BDT')).status, 400);
  assert.equal((await call('POST', '/api/history', { from: 'USD', to: 'BDT', amount: -5 })).status, 400);
  assert.equal((await call('GET', '/api/nope')).status, 404);
  assert.equal((await call('PATCH', '/api/history/999999', { saved: true })).status, 404);
});
