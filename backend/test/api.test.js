const { test, before, after, beforeEach } = require('node:test');
const assert = require('node:assert/strict');
const jwt = require('jsonwebtoken');
const h = require('./helpers');

let base;
before(async () => { base = await h.start(); });
after(async () => { await h.stop(); });
beforeEach(() => h.reset());

const validMood = {
  type: 'daily', emotions: ['calm', 'happy'], intensity: 4, triggers: ['work'],
  note: 'Hari yang baik', dateKey: '2026-11-30',
  createdAt: '2026-11-30T02:15:00.000Z', updatedAt: '2026-11-30T02:15:00.000Z',
};

// ---------- autentikasi ----------
test('semua route data menolak request tanpa token (401)', async () => {
  const routes = [
    ['GET', '/api/moods'], ['PUT', '/api/moods/daily_20261130'], ['DELETE', '/api/moods/x'],
    ['GET', '/api/journals'], ['PUT', '/api/journals/j1'],
    ['GET', '/api/reflections'], ['PUT', '/api/reflections/r1'],
    ['GET', '/api/reminder'], ['PUT', '/api/reminder'],
    ['GET', '/api/activities'], ['PUT', '/api/activities/logs/a1'],
    ['PUT', '/api/activities/saved/walk'], ['POST', '/api/demo/seed'],
  ];
  for (const [m, u] of routes) {
    const r = await h.call(base, m, u, { token: null, body: {} });
    assert.equal(r.status, 401, `${m} ${u}`);
  }
  assert.equal(h.calls.length, 0, 'tidak boleh ada query database tanpa token');
});

test('token dengan algoritma "none" atau rahasia lain ditolak', async () => {
  const none = jwt.sign({ sub: h.USER.id }, '', { algorithm: 'none' });
  assert.equal((await h.call(base, 'GET', '/api/moods', { token: none })).status, 401);
  const other = jwt.sign({ sub: h.USER.id }, 'rahasia-lain-yang-salah-0000');
  assert.equal((await h.call(base, 'GET', '/api/moods', { token: other })).status, 401);
});

// ---------- mood: validasi ----------
test('PUT /api/moods/:id menolak data yang salah (400) tanpa menyentuh database', async () => {
  const cases = {
    'perasaan tidak dikenal': { ...validMood, emotions: ['bahagia'] },
    'perasaan kosong': { ...validMood, emotions: [] },
    'intensitas 6': { ...validMood, intensity: 6 },
    'intensitas teks': { ...validMood, intensity: '3' },
    'type salah': { ...validMood, type: 'weekly' },
    'trigger salah': { ...validMood, triggers: ['hobi'] },
    'tanggal 31 Februari': { ...validMood, dateKey: '2026-02-31' },
    'format tanggal': { ...validMood, dateKey: '30-11-2026' },
    'waktu tanpa zona': { ...validMood, createdAt: '2026-11-30T09:15:00' },
    'catatan 501 karakter': { ...validMood, note: 'a'.repeat(501) },
  };
  for (const [name, body] of Object.entries(cases)) {
    const r = await h.call(base, 'PUT', '/api/moods/daily_20261130', { body });
    assert.equal(r.status, 400, name);
    assert.ok(r.json.message, name);
  }
  const badId = await h.call(base, 'PUT', '/api/moods/..%2Fhack', { body: validMood });
  assert.equal(badId.status, 400);
  assert.equal(h.calls.filter((c) => /mood_entries/.test(c.sql)).length, 0);
});

test('body JSON rusak -> 400, bukan 500', async () => {
  const r = await h.call(base, 'PUT', '/api/moods/daily_20261130', { raw: '{rusak' });
  assert.equal(r.status, 400);
});

// ---------- mood: simpan ----------
test('PUT /api/moods/:id menyimpan check-in milik user yang login', async () => {
  h.state.respond = (sql) => {
    if (/INSERT INTO mood_entries/.test(sql)) {
      return { rowCount: 1, rows: [{
        id: 'daily_20261130', entry_type: 'daily', emotions: ['calm', 'happy'], intensity: 4,
        triggers: ['work'], note: 'Hari yang baik', date_key: '2026-11-30',
        created_at: new Date('2026-11-30T02:15:00Z'), updated_at: new Date('2026-11-30T02:15:00Z'),
        inserted: true,
      }] };
    }
  };
  const r = await h.call(base, 'PUT', '/api/moods/daily_20261130', { body: validMood });
  assert.equal(r.status, 201);
  assert.deepEqual(r.json.entry, {
    id: 'daily_20261130', type: 'daily', emotions: ['calm', 'happy'], intensity: 4,
    triggers: ['work'], note: 'Hari yang baik', dateKey: '2026-11-30',
    createdAt: '2026-11-30T02:15:00.000Z', updatedAt: '2026-11-30T02:15:00.000Z',
  });
  const insert = h.calls.find((c) => /INSERT INTO mood_entries/.test(c.sql));
  assert.equal(insert.params[0], h.USER.id, 'user_id harus dari token, bukan dari body');
  assert.equal(insert.params[1], 'daily_20261130');
  assert.deepEqual(insert.params.slice(2, 5), ['daily', ['calm', 'happy'], 4]);
});

test('user_id di body diabaikan (tidak bisa menulis ke akun orang lain)', async () => {
  h.state.respond = (sql) => /INSERT INTO mood_entries/.test(sql) && { rowCount: 1, rows: [{
    id: 'quick_1', entry_type: 'quick', emotions: ['calm'], intensity: 4, triggers: ['work'], note: null,
    date_key: '2026-11-30', created_at: new Date(), updated_at: new Date(), inserted: true }] };
  await h.call(base, 'PUT', '/api/moods/quick_1', {
    body: { ...validMood, type: 'quick', user_id: 'orang-lain', userId: 'orang-lain' },
  });
  const insert = h.calls.find((c) => /INSERT INTO mood_entries/.test(c.sql));
  assert.equal(insert.params[0], h.USER.id);
});

test('check-in daily ganda di hari yang sama -> 409 dengan pesan jelas', async () => {
  h.state.respond = (sql) => {
    if (/INSERT INTO mood_entries/.test(sql)) {
      throw Object.assign(new Error('dup'), { code: '23505', constraint: 'mood_one_daily_per_day' });
    }
  };
  const r = await h.call(base, 'PUT', '/api/moods/daily_lain', { body: validMood });
  assert.equal(r.status, 409);
  assert.match(r.json.message, /Daily Check-in/);
});

test('GET /api/moods hanya membaca milik user & mendukung filter tanggal', async () => {
  const r = await h.call(base, 'GET', '/api/moods?from=2026-11-01&to=2026-11-30');
  assert.equal(r.status, 200);
  assert.deepEqual(r.json, { entries: [] });
  const q = h.calls.find((c) => /FROM mood_entries/.test(c.sql));
  assert.deepEqual(q.params, [h.USER.id, '2026-11-01', '2026-11-30']);
  assert.equal((await h.call(base, 'GET', '/api/moods?from=kemarin')).status, 400);
});

test('DELETE /api/moods/:id memakai transaksi dan mengosongkan tautan jurnal/aktivitas', async () => {
  const r = await h.call(base, 'DELETE', '/api/moods/quick_1');
  assert.equal(r.status, 200);
  const sqls = h.dataCalls().map((c) => c.sql.replace(/\s+/g, ' ').slice(0, 40));
  assert.equal(sqls[0], 'BEGIN');
  assert.equal(sqls.at(-1), 'COMMIT');
  assert.ok(h.calls.some((c) => /UPDATE journals SET mood_entry_id = NULL/.test(c.sql)));
  assert.ok(h.calls.some((c) => /UPDATE activity_logs SET mood_entry_id = NULL/.test(c.sql)));
});

// ---------- jurnal, refleksi, pengingat, aktivitas ----------
test('jurnal: judul kosong / isi kosong ditolak, data valid disimpan', async () => {
  const base1 = { title: 'Judul', content: 'Isi', moodEntryId: 'daily_20261130' };
  assert.equal((await h.call(base, 'PUT', '/api/journals/j1', { body: { ...base1, title: '  ' } })).status, 400);
  assert.equal((await h.call(base, 'PUT', '/api/journals/j1', { body: { ...base1, content: '' } })).status, 400);
  h.state.respond = (sql) => /INSERT INTO journals/.test(sql) && { rowCount: 1, rows: [{
    id: 'j1', title: 'Judul', content: 'Isi', mood_entry_id: 'daily_20261130', activity_log_id: null,
    created_at: new Date('2026-11-30T02:00:00Z'), updated_at: new Date('2026-11-30T02:00:00Z'), inserted: true }] };
  const ok = await h.call(base, 'PUT', '/api/journals/j1', { body: base1 });
  assert.equal(ok.status, 201);
  assert.equal(ok.json.journal.moodEntryId, 'daily_20261130');
});

test('refleksi: jawaban kosong ditolak, valid disimpan', async () => {
  const b = { questionId: 'q_grateful', question: 'Apa yang kamu syukuri?', answer: 'Teman', dateKey: '2026-11-30' };
  assert.equal((await h.call(base, 'PUT', '/api/reflections/r1', { body: { ...b, answer: '' } })).status, 400);
  h.state.respond = (sql) => /INSERT INTO reflections/.test(sql) && { rowCount: 1, rows: [{
    id: 'r1', question_id: 'q_grateful', question: b.question, answer: 'Teman', date_key: '2026-11-30',
    created_at: new Date(), updated_at: new Date(), inserted: false }] };
  const ok = await h.call(base, 'PUT', '/api/reflections/r1', { body: b });
  assert.equal(ok.status, 200);
  assert.equal(ok.json.reflection.questionId, 'q_grateful');
});

test('pengingat: GET bawaan bila belum ada; PUT memvalidasi jam & menit', async () => {
  const g = await h.call(base, 'GET', '/api/reminder');
  assert.deepEqual(g.json, { reminder: { isEnabled: false, hour: 20, minute: 0 } });
  for (const bad of [{ isEnabled: 'ya', hour: 8, minute: 0 }, { isEnabled: true, hour: 24, minute: 0 },
                     { isEnabled: true, hour: 8, minute: 60 }, { isEnabled: true, hour: 8.5, minute: 0 }]) {
    assert.equal((await h.call(base, 'PUT', '/api/reminder', { body: bad })).status, 400);
  }
  h.state.respond = (sql) => /INSERT INTO reminders/.test(sql) && { rowCount: 1, rows: [{ is_enabled: true, hour: 7, minute: 30 }] };
  const ok = await h.call(base, 'PUT', '/api/reminder', { body: { isEnabled: true, hour: 7, minute: 30 } });
  assert.deepEqual(ok.json, { reminder: { isEnabled: true, hour: 7, minute: 30 } });
});

test('aktivitas: log divalidasi; simpan/batal simpan berfungsi', async () => {
  const log = { activityId: 'breathing', moodEntryId: null, status: 'done',
    startedAt: '2026-11-30T02:00:00Z', completedAt: '2026-11-30T02:05:00Z', afterFeeling: 'calm' };
  assert.equal((await h.call(base, 'PUT', '/api/activities/logs/act_1', { body: { ...log, status: 'selesai' } })).status, 400);
  assert.equal((await h.call(base, 'PUT', '/api/activities/logs/act_1', { body: { ...log, afterFeeling: 'bahagia' } })).status, 400);
  h.state.respond = (sql) => /INSERT INTO activity_logs/.test(sql) && { rowCount: 1, rows: [{
    id: 'act_1', activity_id: 'breathing', mood_entry_id: null, status: 'done',
    started_at: new Date(log.startedAt), completed_at: new Date(log.completedAt),
    after_feeling: 'calm', after_note: null, created_at: new Date(), updated_at: new Date(), inserted: true }] };
  assert.equal((await h.call(base, 'PUT', '/api/activities/logs/act_1', { body: log })).status, 201);
  assert.deepEqual((await h.call(base, 'PUT', '/api/activities/saved/walk')).json, { activityId: 'walk', saved: true });
  assert.deepEqual((await h.call(base, 'DELETE', '/api/activities/saved/walk')).json, { activityId: 'walk', saved: false });
  assert.equal((await h.call(base, 'PUT', '/api/activities/saved/ID%20SALAH!')).status, 400);
});

// ---------- demo ----------
test('POST /api/demo/seed: ditolak untuk akun biasa, jalan untuk akun demo', async () => {
  assert.equal((await h.call(base, 'POST', '/api/demo/seed', { body: {} })).status, 403);

  h.state.user = h.DEMO_USER;
  assert.equal((await h.call(base, 'POST', '/api/demo/seed', { body: { tzOffsetMinutes: 99999 } })).status, 400);
  h.calls.length = 0;
  h.state.respond = (sql) => /SELECT 1 FROM/.test(sql) && { rows: [], rowCount: 0 }; // semua tabel kosong
  const r = await h.call(base, 'POST', '/api/demo/seed', { body: { tzOffsetMinutes: 420 } });
  assert.equal(r.status, 200);
  assert.ok(r.json.seeded.moods >= 20, `mood contoh: ${r.json.seeded.moods}`);
  assert.equal(r.json.seeded.journals, 3);
  assert.equal(r.json.seeded.reflections, 3);
  assert.ok(h.calls.some((c) => c.sql === 'COMMIT'));
});

test('POST /api/demo/seed tidak menimpa data yang sudah ada', async () => {
  h.state.user = h.DEMO_USER;
  h.state.respond = (sql) => /SELECT 1 FROM/.test(sql) && { rows: [{ '?column?': 1 }], rowCount: 1 }; // sudah terisi
  const r = await h.call(base, 'POST', '/api/demo/seed', { body: {} });
  assert.deepEqual(r.json.seeded, { moods: 0, journals: 0, reflections: 0 });
  assert.equal(h.calls.filter((c) => /INSERT/.test(c.sql)).length, 0);
});

// ---------- konsistensi SQL ----------
test('di semua query, jumlah parameter cocok dengan placeholder $n', async () => {
  h.state.user = h.DEMO_USER;
  h.state.respond = (sql) => /SELECT 1 FROM/.test(sql) && { rows: [], rowCount: 0 };
  const reqs = [
    ['GET', '/api/moods?from=2026-11-01&to=2026-11-30'], ['GET', '/api/moods'],
    ['PUT', '/api/moods/daily_20261130', validMood], ['DELETE', '/api/moods/daily_20261130'], ['DELETE', '/api/moods'],
    ['GET', '/api/journals'], ['PUT', '/api/journals/j1', { title: 'a', content: 'b', moodEntryId: 'm' }],
    ['DELETE', '/api/journals/j1'], ['DELETE', '/api/journals'],
    ['GET', '/api/reflections'], ['PUT', '/api/reflections/r1', { questionId: 'q_a', question: 'q', answer: 'a', dateKey: '2026-11-30' }],
    ['DELETE', '/api/reflections/r1'], ['DELETE', '/api/reflections'],
    ['GET', '/api/reminder'], ['PUT', '/api/reminder', { isEnabled: true, hour: 8, minute: 0 }],
    ['GET', '/api/activities'], ['PUT', '/api/activities/logs/a1', { activityId: 'walk', status: 'inProgress', startedAt: '2026-11-30T02:00:00Z' }],
    ['PUT', '/api/activities/saved/walk'], ['DELETE', '/api/activities/saved/walk'], ['DELETE', '/api/activities'],
    ['POST', '/api/demo/seed', {}],
  ];
  for (const [m, u, b] of reqs) {
    h.state.respond = (sql) => /SELECT 1 FROM/.test(sql) ? { rows: [], rowCount: 0 }
      : /INSERT INTO/.test(sql) ? { rowCount: 1, rows: [{ inserted: true, created_at: new Date(), updated_at: new Date(), date_key: '2026-11-30', emotions: [], triggers: [] }] } : null;
    await h.call(base, m, u, { body: b });
  }
  assert.deepEqual(h.placeholderProblems(), []);
});

// ---------- kontrak dengan Flutter ----------
test('menerima persis bentuk JSON yang dikirim ApiMoodRepository.save (Dart)', async () => {
  // Dart: DateTime.toUtc().toIso8601String() memberi mikrodetik, mis. ".123456Z".
  const fromDart = {
    type: 'quick', emotions: ['stressed', 'tired'], intensity: 3, triggers: ['academic'],
    note: null, dateKey: '2026-12-01',
    createdAt: '2026-11-30T20:05:09.123456Z', updatedAt: '2026-11-30T20:05:09.123456Z',
  };
  h.state.respond = (sql) => /INSERT INTO mood_entries/.test(sql) && { rowCount: 1, rows: [{
    id: 'quick_1764533109123456_0', entry_type: 'quick', emotions: fromDart.emotions, intensity: 3,
    triggers: fromDart.triggers, note: null, date_key: '2026-12-01',
    created_at: new Date(fromDart.createdAt), updated_at: new Date(fromDart.updatedAt), inserted: true }] };
  const r = await h.call(base, 'PUT', '/api/moods/quick_1764533109123456_0', { body: fromDart });
  assert.equal(r.status, 201);
  // Dart membaca: id, type, emotions, intensity, triggers, note, dateKey, createdAt, updatedAt
  assert.deepEqual(Object.keys(r.json.entry).sort(),
    ['createdAt', 'dateKey', 'emotions', 'id', 'intensity', 'note', 'triggers', 'type', 'updatedAt']);
  assert.equal(r.json.entry.note, null);
  assert.ok(r.json.entry.createdAt.endsWith('Z'));
});

test('bentuk respons GET sesuai yang dibaca Dart (kunci "entries", "journals", dst.)', async () => {
  assert.ok(Array.isArray((await h.call(base, 'GET', '/api/moods')).json.entries));
  assert.ok(Array.isArray((await h.call(base, 'GET', '/api/journals')).json.journals));
  assert.ok(Array.isArray((await h.call(base, 'GET', '/api/reflections')).json.reflections));
  const a = (await h.call(base, 'GET', '/api/activities')).json;
  assert.ok(Array.isArray(a.logs) && Array.isArray(a.saved));
});
