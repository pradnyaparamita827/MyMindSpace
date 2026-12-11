// UJI INTEGRASI dengan PostgreSQL SUNGGUHAN (tanpa database tiruan).
//
//   Windows (PowerShell):  $env:ALLOW_INTEGRATION_TEST="yes"; npm run test:integration
//   macOS/Linux:           ALLOW_INTEGRATION_TEST=yes npm run test:integration
//
// Memakai database dari file .env. Yang dibuat hanya akun dengan email
// "it_...@mymindspace.test"; semuanya dihapus di akhir (data lain tidak disentuh).
// Skenario mengikuti daftar uji di prompt audit: A register -> login -> mood,
// jurnal, refleksi, pengingat, aktivitas -> cek tabelnya langsung -> buka ulang
// aplikasi -> logout -> B register -> B tidak melihat data A -> update & delete.
require('dotenv').config({ quiet: true });
const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');

if (process.env.ALLOW_INTEGRATION_TEST !== 'yes') {
  console.log('Dilewati: set ALLOW_INTEGRATION_TEST=yes untuk menjalankan uji integrasi.');
  process.exit(0);
}

// Longgarkan pembatas request khusus untuk uji ini (dibaca saat app dimuat).
process.env.RATE_LIMIT_REGISTER_MAX = '1000';
process.env.RATE_LIMIT_LOGIN_MAX = '1000';
process.env.RATE_LIMIT_LOGIN_IP_MAX = '1000';

const db = require('../../src/config/db');
const app = require('../../src/app');

const stamp = Date.now();
const A = { name: 'Uji Satu', email: `it_${stamp}_a@mymindspace.test`, password: 'rahasia123' };
const B = { name: 'Uji Dua', email: `it_${stamp}_b@mymindspace.test`, password: 'rahasia456' };
const today = new Date().toISOString().slice(0, 10);
const compact = today.replaceAll('-', '');
const dailyId = `daily_${compact}`;

let base;
let server;
let tokenA;
let tokenB;
let idA;
let idB;

async function api(method, path, { token, body } = {}) {
  const res = await fetch(base + path, {
    method,
    headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: method === 'GET' || body === undefined ? undefined : JSON.stringify(body),
  });
  let json = null;
  try { json = await res.json(); } catch { /* tanpa isi */ }
  return { status: res.status, json };
}

const count = async (table, userId) =>
  Number((await db.query(`SELECT COUNT(*) AS n FROM ${table} WHERE user_id = $1`, [userId])).rows[0].n);

before(async () => {
  const problem = await db.checkSchema();
  assert.equal(problem, null, `Schema belum siap: ${problem}`);
  await new Promise((resolve) => { server = app.listen(0, resolve); });
  base = `http://127.0.0.1:${server.address().port}`;
});

after(async () => {
  await db.query("DELETE FROM users WHERE email LIKE 'it\\_%@mymindspace.test'"); // CASCADE membersihkan semuanya
  await new Promise((resolve) => server.close(resolve));
  await db.pool.end();
});

test('1-2. A register lalu login; ID unik dan baris masuk ke users', async () => {
  const reg = await api('POST', '/api/auth/register', { body: A });
  assert.equal(reg.status, 201);
  idA = reg.json.user.id;
  const login = await api('POST', '/api/auth/login', { body: { email: A.email, password: A.password } });
  assert.equal(login.status, 200);
  assert.equal(login.json.user.id, idA);
  tokenA = login.json.token;
  const row = (await db.query('SELECT password_hash FROM users WHERE id = $1', [idA])).rows[0];
  assert.match(row.password_hash, /^\$2[aby]\$/, 'password harus tersimpan sebagai hash bcrypt');
  assert.notEqual(row.password_hash, A.password);
  assert.equal((await api('POST', '/api/auth/register', { body: A })).status, 409, 'email ganda ditolak');
});

test('3-4. Mood Check-in masuk ke mood_entries', async () => {
  const body = { type: 'daily', emotions: ['calm', 'happy'], intensity: 4, triggers: ['work'], note: 'uji', dateKey: today,
    createdAt: new Date().toISOString(), updatedAt: new Date().toISOString() };
  const r = await api('PUT', `/api/moods/${dailyId}`, { token: tokenA, body });
  assert.equal(r.status, 201);
  assert.equal(await count('mood_entries', idA), 1);
  const row = (await db.query('SELECT * FROM mood_entries WHERE user_id = $1 AND id = $2', [idA, dailyId])).rows[0];
  assert.deepEqual(row.emotions, ['calm', 'happy']);
  assert.equal(row.intensity, 4);
  // Daily kedua di hari yang sama dengan id berbeda harus ditolak (satu daily per hari)
  const dup = await api('PUT', '/api/moods/daily_lain', { token: tokenA, body });
  assert.equal(dup.status, 409);
  assert.equal(await count('mood_entries', idA), 1);
});

test('5-8. Jurnal dan Refleksi masuk ke tabelnya', async () => {
  const now = new Date().toISOString();
  const j = await api('PUT', '/api/journals/journal_1', { token: tokenA,
    body: { title: 'Judul', content: 'Isi jurnal', moodEntryId: dailyId, createdAt: now, updatedAt: now } });
  assert.equal(j.status, 201);
  assert.equal(await count('journals', idA), 1);
  const r = await api('PUT', '/api/reflections/reflection_1', { token: tokenA,
    body: { questionId: 'q_grateful', question: 'Apa yang kamu syukuri?', answer: 'Teman', dateKey: today, createdAt: now, updatedAt: now } });
  assert.equal(r.status, 201);
  assert.equal(await count('reflections', idA), 1);
});

test('Pengingat dan Aktivitas masuk ke reminders, activity_logs, saved_activities', async () => {
  assert.equal((await api('PUT', '/api/reminder', { token: tokenA, body: { isEnabled: true, hour: 7, minute: 30 } })).status, 200);
  const rem = (await db.query('SELECT * FROM reminders WHERE user_id = $1', [idA])).rows[0];
  assert.deepEqual([rem.is_enabled, rem.hour, rem.minute], [true, 7, 30]);

  const now = new Date().toISOString();
  const log = await api('PUT', '/api/activities/logs/act_1', { token: tokenA, body: {
    activityId: 'breathing', moodEntryId: dailyId, status: 'done', startedAt: now, completedAt: now,
    afterFeeling: 'calm', createdAt: now, updatedAt: now } });
  assert.equal(log.status, 201);
  assert.equal(await count('activity_logs', idA), 1);
  assert.equal((await api('PUT', '/api/activities/saved/walk', { token: tokenA })).status, 200);
  assert.equal(await count('saved_activities', idA), 1);
});

test('11-12. Data bisa diambil kembali (simulasi buka ulang aplikasi memakai token yang sama)', async () => {
  const me = await api('GET', '/api/auth/me', { token: tokenA });
  assert.equal(me.json.user.id, idA);
  assert.equal((await api('GET', '/api/moods', { token: tokenA })).json.entries.length, 1);
  assert.equal((await api('GET', `/api/moods/${dailyId}`, { token: tokenA })).json.entry.note, 'uji');
  assert.equal((await api('GET', '/api/journals/journal_1', { token: tokenA })).json.journal.title, 'Judul');
  assert.equal((await api('GET', '/api/reflections', { token: tokenA })).json.reflections.length, 1);
  assert.equal((await api('GET', '/api/reminder', { token: tokenA })).json.reminder.hour, 7);
  const act = (await api('GET', '/api/activities', { token: tokenA })).json;
  assert.equal(act.logs.length, 1);
  assert.deepEqual(act.saved, ['walk']);
  // waktu kembali sebagai ISO UTC yang sama
  const entry = (await api('GET', `/api/moods/${dailyId}`, { token: tokenA })).json.entry;
  assert.match(entry.createdAt, /Z$/);
});

test('13. A logout: token lama tidak bisa dipakai lagi', async () => {
  const out = await api('POST', '/api/auth/logout', { token: tokenA });
  assert.equal(out.status, 200);
  assert.equal((await api('GET', '/api/moods', { token: tokenA })).status, 401);
  const again = await api('POST', '/api/auth/login', { body: { email: A.email, password: A.password } });
  tokenA = again.json.token;
  assert.equal((await api('GET', '/api/moods', { token: tokenA })).status, 200, 'login baru menghasilkan token baru yang valid');
});

test('14-15. B register & login: tidak melihat atau mengubah data A', async () => {
  const reg = await api('POST', '/api/auth/register', { body: B });
  idB = reg.json.user.id;
  assert.notEqual(idB, idA);
  tokenB = (await api('POST', '/api/auth/login', { body: { email: B.email, password: B.password } })).json.token;

  assert.deepEqual((await api('GET', '/api/moods', { token: tokenB })).json.entries, []);
  assert.deepEqual((await api('GET', '/api/journals', { token: tokenB })).json.journals, []);
  assert.deepEqual((await api('GET', '/api/reflections', { token: tokenB })).json.reflections, []);
  const act = (await api('GET', '/api/activities', { token: tokenB })).json;
  assert.deepEqual([act.logs, act.saved], [[], []]);
  assert.equal((await api('GET', '/api/reminder', { token: tokenB })).json.reminder.isEnabled, false);

  assert.equal((await api('GET', `/api/moods/${dailyId}`, { token: tokenB })).status, 404);
  assert.equal((await api('GET', '/api/journals/journal_1', { token: tokenB })).status, 404);
  // B mencoba menghapus data A dengan id yang sama: tidak ada yang terhapus
  assert.equal((await api('DELETE', `/api/moods/${dailyId}`, { token: tokenB })).json.deleted, 0);
  assert.equal((await api('DELETE', '/api/journals/journal_1', { token: tokenB })).json.deleted, 0);
  // B memakai id yang sama dengan A: tersimpan terpisah, tidak menimpa milik A
  const body = { type: 'daily', emotions: ['sad'], intensity: 2, triggers: [], dateKey: today };
  assert.equal((await api('PUT', `/api/moods/${dailyId}`, { token: tokenB, body })).status, 201);
  assert.equal(await count('mood_entries', idA), 1);
  assert.equal(await count('mood_entries', idB), 1);
  const aEntry = (await api('GET', `/api/moods/${dailyId}`, { token: tokenA })).json.entry;
  assert.deepEqual(aEntry.emotions, ['calm', 'happy'], 'data A tidak boleh berubah');
});

test('16. Update dan delete pada setiap fitur', async () => {
  // update (id sama = 200, bukan duplikat)
  const now = new Date().toISOString();
  const up = await api('PUT', `/api/moods/${dailyId}`, { token: tokenA, body: {
    type: 'daily', emotions: ['tired'], intensity: 2, triggers: ['health'], note: 'diubah', dateKey: today,
    createdAt: now, updatedAt: now } });
  assert.equal(up.status, 200);
  assert.equal(up.json.entry.note, 'diubah');
  assert.equal(await count('mood_entries', idA), 1);
  assert.equal((await api('PUT', '/api/journals/journal_1', { token: tokenA,
    body: { title: 'Baru', content: 'Isi baru', moodEntryId: dailyId, createdAt: now, updatedAt: now } })).status, 200);
  assert.equal((await api('GET', '/api/journals/journal_1', { token: tokenA })).json.journal.title, 'Baru');
  assert.equal((await api('PUT', '/api/reflections/reflection_1', { token: tokenA,
    body: { questionId: 'q_grateful', question: 'Apa yang kamu syukuri?', answer: 'Keluarga', dateKey: today, createdAt: now, updatedAt: now } })).status, 200);
  assert.equal((await api('PUT', '/api/reminder', { token: tokenA, body: { isEnabled: false, hour: 21, minute: 0 } })).json.reminder.hour, 21);
  assert.equal((await api('PUT', '/api/activities/logs/act_1', { token: tokenA, body: {
    activityId: 'breathing', moodEntryId: dailyId, status: 'inProgress', startedAt: now, createdAt: now, updatedAt: now } })).status, 200);

  // delete: hapus check-in -> tautan di jurnal/aktivitas dikosongkan
  assert.equal((await api('DELETE', `/api/moods/${dailyId}`, { token: tokenA })).json.deleted, 1);
  assert.equal((await api('GET', '/api/journals/journal_1', { token: tokenA })).json.journal.moodEntryId, null);
  assert.equal((await api('DELETE', '/api/journals/journal_1', { token: tokenA })).json.deleted, 1);
  assert.equal((await api('DELETE', '/api/reflections/reflection_1', { token: tokenA })).json.deleted, 1);
  assert.equal((await api('DELETE', '/api/activities/saved/walk', { token: tokenA })).status, 200);
  assert.equal((await api('DELETE', '/api/activities/logs/act_1', { token: tokenA })).json.deleted, 1);
  assert.equal((await api('DELETE', '/api/reminder', { token: tokenA })).json.deleted, 1);
  for (const t of ['mood_entries', 'journals', 'reflections', 'activity_logs', 'saved_activities', 'reminders']) {
    assert.equal(await count(t, idA), 0, `${t} milik A harus kosong`);
  }
  assert.equal(await count('mood_entries', idB), 1, 'data B tetap utuh');
});

test('Hapus akun menghapus seluruh datanya (CASCADE) dan token tidak berlaku lagi', async () => {
  assert.equal((await api('DELETE', '/api/auth/me', { token: tokenB })).status, 200);
  assert.equal(await count('mood_entries', idB), 0);
  assert.equal((await api('GET', '/api/moods', { token: tokenB })).status, 401);
});
