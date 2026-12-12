const { test } = require('node:test');
const assert = require('node:assert/strict');
process.env.JWT_SECRET = 'rahasia-untuk-pengujian-saja-1234567890';
process.env.ENABLE_DEMO_ACCOUNT = 'true';
const demo = require('../src/services/demoService');
const v = require('../src/utils/dataValidators');

const NOW = Date.UTC(2026, 10, 30, 20, 0, 0); // 30 Nov 2026 20:00 UTC = 1 Des 03:00 WIB

test('"hari ini" mengikuti zona waktu pengguna', () => {
  assert.equal(demo.makeCalendar(0, NOW)(0).dateKey, '2026-11-30');
  assert.equal(demo.makeCalendar(420, NOW)(0).dateKey, '2026-12-01');
  assert.equal(demo.makeCalendar(420, NOW)(1).dateKey, '2026-11-30');
  // 08:30 WIB = 01:30 UTC
  assert.equal(demo.makeCalendar(420, NOW)(1, 8, 30).at, '2026-11-30T01:30:00.000Z');
});

test('semua data contoh lolos validasi yang sama dengan endpoint (dan CHECK di schema)', () => {
  const day = demo.makeCalendar(420, NOW);
  const moods = demo.buildDemoMoods(day);
  assert.ok(moods.length >= 20);
  assert.equal(new Set(moods.map((m) => m.id)).size, moods.length, 'id harus unik');
  for (const m of moods) v.moodEntry(m); // melempar bila tidak valid
  const dailyPerDay = moods.filter((m) => m.type === 'daily').map((m) => m.dateKey);
  assert.equal(new Set(dailyPerDay).size, dailyPerDay.length, 'maksimal satu daily per hari');
  for (const m of moods.filter((m) => m.type === 'daily')) {
    assert.equal(m.id, `daily_${m.dateKey.replaceAll('-', '')}`, 'id daily harus sama dengan rumus di Flutter');
  }
  for (const j of demo.buildDemoJournals(day)) v.journal({ ...j, activityLogId: null });
  for (const r of demo.buildDemoReflections(day)) v.reflection(r);
  // jurnal demo pertama menaut ke check-in kemarin yang pasti ada
  const link = demo.buildDemoJournals(day)[0].moodEntryId;
  assert.ok(moods.some((m) => m.id === link));
});

test('data contoh sama setiap kali dibuat (seed tetap)', () => {
  const day = demo.makeCalendar(420, NOW);
  assert.deepEqual(demo.buildDemoMoods(day), demo.buildDemoMoods(day));
});
