// CRUD check-in mood -> tabel mood_entries.
// Bentuk JSON sama dengan MoodRepository._toJson di Flutter.
// Semua query selalu memakai `user_id = req.user.id`, jadi pengguna hanya bisa
// melihat dan mengubah datanya sendiri.
const db = require('../config/db');
const v = require('../utils/dataValidators');
const firstOrNotFound = require('../utils/notFound');

const COLUMNS = `id, entry_type, emotions, intensity, triggers, note,
                 date_key, created_at, updated_at`;

function toJson(r) {
  return {
    id: r.id,
    type: r.entry_type,
    emotions: r.emotions,
    intensity: r.intensity,
    triggers: r.triggers,
    note: r.note,
    dateKey: r.date_key,
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}

// GET /api/moods?from=2026-11-01&to=2026-11-30   (from/to opsional, berdasarkan dateKey)
async function list(req, res) {
  const params = [req.user.id];
  let where = 'user_id = $1';
  if (req.query.from !== undefined) {
    params.push(v.dateKey(req.query.from));
    where += ` AND date_key >= $${params.length}::date`;
  }
  if (req.query.to !== undefined) {
    params.push(v.dateKey(req.query.to));
    where += ` AND date_key <= $${params.length}::date`;
  }
  const { rows } = await db.query(
    `SELECT ${COLUMNS} FROM mood_entries
      WHERE ${where}
      ORDER BY created_at DESC, id DESC`,
    params
  );
  res.json({ entries: rows.map(toJson) });
}

// GET /api/moods/:id   -> satu data (404 bila tidak ada / bukan milik akun ini)
async function getOne(req, res) {
  const id = v.recordId(req.params.id);
  const result = await db.query(
    `SELECT ${COLUMNS} FROM mood_entries WHERE user_id = $1 AND id = $2`,
    [req.user.id, id]
  );
  res.json({ entry: toJson(firstOrNotFound(result, 'Check-in')) });
}

// PUT /api/moods/:id   -> simpan (baru) atau perbarui (id sama). Aman diulang.
// ID dibuat Flutter: "daily_20261130" (satu per hari) atau "quick_...".
async function upsert(req, res) {
  const id = v.recordId(req.params.id);
  const d = v.moodEntry(req.body);

  const { rows } = await db.query(
    `INSERT INTO mood_entries
       (user_id, id, entry_type, emotions, intensity, triggers, note, date_key,
        created_at, updated_at)
     VALUES ($1, $2, $3, $4::text[], $5, $6::text[], $7, $8::date,
             COALESCE($9::timestamptz, NOW()), COALESCE($10::timestamptz, NOW()))
     ON CONFLICT (user_id, id) DO UPDATE SET
       emotions   = EXCLUDED.emotions,
       intensity  = EXCLUDED.intensity,
       triggers   = EXCLUDED.triggers,
       note       = EXCLUDED.note,
       updated_at = EXCLUDED.updated_at
     RETURNING ${COLUMNS}, (xmax = 0) AS inserted`,
    [req.user.id, id, d.type, d.emotions, d.intensity, d.triggers, d.note,
     d.dateKey, d.createdAt, d.updatedAt]
  );
  res.status(rows[0].inserted ? 201 : 200).json({ entry: toJson(rows[0]) });
}

// DELETE /api/moods/:id
// Jurnal & aktivitas yang menaut ke check-in ini dikosongkan tautannya
// (dulu dikerjakan FOREIGN KEY ... ON DELETE SET NULL).
async function remove(req, res) {
  const id = v.recordId(req.params.id);
  const deleted = await db.withTransaction(async (tx) => {
    const r = await tx.query(
      'DELETE FROM mood_entries WHERE user_id = $1 AND id = $2',
      [req.user.id, id]
    );
    await tx.query(
      'UPDATE journals SET mood_entry_id = NULL WHERE user_id = $1 AND mood_entry_id = $2',
      [req.user.id, id]
    );
    await tx.query(
      'UPDATE activity_logs SET mood_entry_id = NULL WHERE user_id = $1 AND mood_entry_id = $2',
      [req.user.id, id]
    );
    return r.rowCount;
  });
  res.json({ deleted });
}

// DELETE /api/moods   -> hapus SEMUA check-in milik pengguna ini
async function removeAll(req, res) {
  const deleted = await db.withTransaction(async (tx) => {
    const r = await tx.query('DELETE FROM mood_entries WHERE user_id = $1', [req.user.id]);
    await tx.query('UPDATE journals SET mood_entry_id = NULL WHERE user_id = $1', [req.user.id]);
    await tx.query('UPDATE activity_logs SET mood_entry_id = NULL WHERE user_id = $1', [req.user.id]);
    return r.rowCount;
  });
  res.json({ deleted });
}

module.exports = { list, getOne, upsert, remove, removeAll };
