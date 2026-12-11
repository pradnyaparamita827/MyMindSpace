const { test, before, after, beforeEach } = require('node:test');
const assert = require('node:assert/strict');
const express = require('express');
const jwt = require('jsonwebtoken');
const h = require('./helpers');
const { rateLimit } = require('../src/middleware/security');

let base;
before(async () => { base = await h.start(); });
after(async () => { await h.stop(); });
beforeEach(() => h.reset());

// ---------- header & CORS ----------
test('header keamanan terpasang dan x-powered-by dimatikan', async () => {
  const r = await h.call(base, 'GET', '/api/health', { token: null });
  assert.equal(r.headers.get('x-content-type-options'), 'nosniff');
  assert.equal(r.headers.get('x-frame-options'), 'DENY');
  assert.equal(r.headers.get('cache-control'), 'no-store');
  assert.match(r.headers.get('content-security-policy'), /default-src 'none'/);
  assert.equal(r.headers.get('x-powered-by'), null);
});

test('CORS: localhost diizinkan, situs lain tidak; tanpa Origin (mobile) tetap jalan', async () => {
  const ok = await h.call(base, 'GET', '/api/health', { token: null, headers: { Origin: 'http://localhost:5555' } });
  assert.equal(ok.headers.get('access-control-allow-origin'), 'http://localhost:5555');
  const bad = await h.call(base, 'GET', '/api/health', { token: null, headers: { Origin: 'https://jahat.example' } });
  assert.equal(bad.headers.get('access-control-allow-origin'), null);
  assert.equal((await h.call(base, 'GET', '/api/health', { token: null })).status, 200);
});

// ---------- token ----------
test('token kedaluwarsa dan token palsu diberi pesan berbeda, keduanya 401', async () => {
  const expired = jwt.sign({ sub: h.USER.id }, process.env.JWT_SECRET, { expiresIn: -10 });
  const e = await h.call(base, 'GET', '/api/moods', { token: expired });
  assert.equal(e.status, 401);
  assert.match(e.json.message, /Sesi berakhir/);
  const f = await h.call(base, 'GET', '/api/moods', { token: 'bukan.token.valid' });
  assert.equal(f.status, 401);
  assert.match(f.json.message, /Token tidak valid/);
});

test('token yang sudah di-logout ditolak (401)', async () => {
  h.state.revoked = true;
  const r = await h.call(base, 'GET', '/api/moods');
  assert.equal(r.status, 401);
  assert.equal(h.dataCalls().length, 0);
});

test('POST /api/auth/logout mencatat jti token ke revoked_tokens', async () => {
  const token = h.sign(h.USER.id);
  const { jti, exp } = jwt.decode(token);
  assert.ok(jti, 'setiap token harus punya jti');
  const r = await h.call(base, 'POST', '/api/auth/logout', { token });
  assert.equal(r.status, 200);
  const insert = h.calls.find((c) => /INSERT INTO revoked_tokens/.test(c.sql));
  assert.deepEqual(insert.params, [jti, exp]);
  assert.ok(h.calls.some((c) => /DELETE FROM revoked_tokens WHERE expires_at/.test(c.sql)));
  assert.equal((await h.call(base, 'POST', '/api/auth/logout', { token: null })).status, 401);
});

// ---------- rate limit ----------
test('login: percobaan GAGAL berulang diblokir 429, login benar tidak dihitung', async () => {
  // Pemakaian email berbeda supaya tidak bentrok dengan tes lain.
  const email = 'korban@test.com';
  const attempt = () => h.call(base, 'POST', '/api/auth/login', { token: null, body: { email, password: 'salah-terus' } });
  const statuses = [];
  for (let i = 0; i < 10; i++) statuses.push((await attempt()).status);
  assert.deepEqual(statuses.slice(0, 8), Array(8).fill(401));
  assert.deepEqual(statuses.slice(8), [429, 429]);
  const blocked = await attempt();
  assert.ok(blocked.headers.get('retry-after'));
  // email lain dari IP yang sama tidak ikut terblokir
  const other = await h.call(base, 'POST', '/api/auth/login', { token: null, body: { email: 'lain@test.com', password: 'x' } });
  assert.equal(other.status, 401);
});

test('rateLimit: jendela waktu, skipSuccessful, dan kunci terpisah', async () => {
  const app = express();
  app.use(express.json());
  app.post('/hit', rateLimit({ windowMs: 60_000, max: 2, key: (r) => r.body.k }), (req, res) => res.json({ ok: true }));
  app.post('/fail', rateLimit({ windowMs: 60_000, max: 2, skipSuccessful: true, key: (r) => r.body.k }),
    (req, res) => res.status(req.body.good ? 200 : 401).json({}));
  const srv = await new Promise((resolve) => { const s = app.listen(0, () => resolve(s)); });
  const url = `http://127.0.0.1:${srv.address().port}`;
  const post = async (path, body) => (await fetch(url + path, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) })).status;
  try {
    assert.deepEqual([await post('/hit', { k: 'a' }), await post('/hit', { k: 'a' }), await post('/hit', { k: 'a' })], [200, 200, 429]);
    assert.equal(await post('/hit', { k: 'b' }), 200); // kunci lain tidak terpengaruh
    for (let i = 0; i < 5; i++) assert.equal(await post('/fail', { k: 'c', good: true }), 200); // sukses tidak dihitung
    assert.deepEqual([await post('/fail', { k: 'd' }), await post('/fail', { k: 'd' }), await post('/fail', { k: 'd' })], [401, 401, 429]);
  } finally {
    await new Promise((resolve) => srv.close(resolve));
  }
});

test('register dibatasi per IP', async () => {
  const body = { name: 'Budi', email: 'baru@test.com', password: 'abc12345' };
  h.state.respond = (sql) => /INSERT INTO users/.test(sql) && { rowCount: 1, rows: [{ id: h.USER.id, name: 'Budi', email: 'baru@test.com' }] };
  const codes = [];
  for (let i = 0; i < 12; i++) codes.push((await h.call(base, 'POST', '/api/auth/register', { token: null, body })).status);
  assert.equal(codes.filter((c) => c === 201).length, 10);
  assert.deepEqual(codes.slice(10), [429, 429]);
});

// ---------- endpoint tambahan ----------
test('GET detail: 404 bila tidak ada / milik akun lain, 200 bila ada', async () => {
  for (const [path, label] of [['/api/moods/x1', 'Check-in'], ['/api/journals/x1', 'Jurnal'], ['/api/reflections/x1', 'Refleksi']]) {
    const r = await h.call(base, 'GET', path);
    assert.equal(r.status, 404, path);
    assert.match(r.json.message, new RegExp(label));
  }
  const q = h.calls.find((c) => /FROM mood_entries WHERE user_id = \$1 AND id = \$2/.test(c.sql));
  assert.deepEqual(q.params, [h.USER.id, 'x1']);
  h.state.respond = (sql) => /FROM mood_entries/.test(sql) && { rowCount: 1, rows: [{
    id: 'x1', entry_type: 'quick', emotions: ['calm'], intensity: 2, triggers: [], note: null,
    date_key: '2026-11-30', created_at: new Date(), updated_at: new Date() }] };
  assert.equal((await h.call(base, 'GET', '/api/moods/x1')).json.entry.id, 'x1');
});

test('DELETE /api/reminder, GET /api/activities/saved, DELETE /api/activities/logs/:id', async () => {
  assert.deepEqual((await h.call(base, 'DELETE', '/api/reminder')).json, { deleted: 0 });
  h.state.respond = (sql) => /FROM saved_activities/.test(sql) && { rowCount: 2, rows: [{ activity_id: 'walk' }, { activity_id: 'breathing' }] };
  assert.deepEqual((await h.call(base, 'GET', '/api/activities/saved')).json, { saved: ['walk', 'breathing'] });
  assert.deepEqual((await h.call(base, 'DELETE', '/api/activities/logs/act_1')).json, { deleted: 0 });
  const d = h.calls.find((c) => /DELETE FROM activity_logs WHERE user_id = \$1 AND id = \$2/.test(c.sql));
  assert.deepEqual(d.params, [h.USER.id, 'act_1']);
});
