// CRUD jurnal -> tabel journals. Bentuk JSON sama dengan JournalRepository._toJson.
const db = require('../config/db');
const v = require('../utils/dataValidators');
const firstOrNotFound = require('../utils/notFound');

const COLUMNS = `id, title, content, mood_entry_id, activity_log_id, created_at, updated_at`;

function toJson(r) {
  return {
    id: r.id,
    title: r.title,
    content: r.content,
    moodEntryId: r.mood_entry_id,
    activityLogId: r.activity_log_id,
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}

// GET /api/journals
async function list(req, res) {
  const { rows } = await db.query(
    `SELECT ${COLUMNS} FROM journals
      WHERE user_id = $1
      ORDER BY created_at DESC, id DESC`,
    [req.user.id]
  );
  res.json({ journals: rows.map(toJson) });
}

// GET /api/journals/:id   -> satu data (404 bila tidak ada / bukan milik akun ini)
async function getOne(req, res) {
  const id = v.recordId(req.params.id);
  const result = await db.query(
    `SELECT ${COLUMNS} FROM journals WHERE user_id = $1 AND id = $2`,
    [req.user.id, id]
  );
  res.json({ journal: toJson(firstOrNotFound(result, 'Jurnal')) });
}

// PUT /api/journals/:id   -> simpan baru atau perbarui judul/isi
async function upsert(req, res) {
  const id = v.recordId(req.params.id);
  const d = v.journal(req.body);

  const { rows } = await db.query(
    `INSERT INTO journals
       (user_id, id, title, content, mood_entry_id, activity_log_id, created_at, updated_at)
     VALUES ($1, $2, $3, $4, $5, $6,
             COALESCE($7::timestamptz, NOW()), COALESCE($8::timestamptz, NOW()))
     ON CONFLICT (user_id, id) DO UPDATE SET
       title      = EXCLUDED.title,
       content    = EXCLUDED.content,
       updated_at = EXCLUDED.updated_at
     RETURNING ${COLUMNS}, (xmax = 0) AS inserted`,
    [req.user.id, id, d.title, d.content, d.moodEntryId, d.activityLogId,
     d.createdAt, d.updatedAt]
  );
  res.status(rows[0].inserted ? 201 : 200).json({ journal: toJson(rows[0]) });
}

// DELETE /api/journals/:id
async function remove(req, res) {
  const id = v.recordId(req.params.id);
  const r = await db.query('DELETE FROM journals WHERE user_id = $1 AND id = $2', [
    req.user.id,
    id,
  ]);
  res.json({ deleted: r.rowCount });
}

// DELETE /api/journals
async function removeAll(req, res) {
  const r = await db.query('DELETE FROM journals WHERE user_id = $1', [req.user.id]);
  res.json({ deleted: r.rowCount });
}

module.exports = { list, getOne, upsert, remove, removeAll };
