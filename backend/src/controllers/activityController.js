// Riwayat aktivitas (activity_logs) dan aktivitas tersimpan (saved_activities).
// Daftar 29 aktivitas tetap di aplikasi; di sini hanya id-nya (teks).
const db = require('../config/db');
const v = require('../utils/dataValidators');

const LOG_COLUMNS = `id, activity_id, mood_entry_id, status, started_at, completed_at,
                     after_feeling, after_note, created_at, updated_at`;

function logToJson(r) {
  return {
    id: r.id,
    activityId: r.activity_id,
    moodEntryId: r.mood_entry_id,
    status: r.status,
    startedAt: r.started_at,
    completedAt: r.completed_at,
    afterFeeling: r.after_feeling,
    afterNote: r.after_note,
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}

// GET /api/activities   -> { logs: [...], saved: ['breathing', ...] }
async function list(req, res) {
  const [logs, saved] = await Promise.all([
    db.query(
      `SELECT ${LOG_COLUMNS} FROM activity_logs
        WHERE user_id = $1
        ORDER BY updated_at DESC, id DESC`,
      [req.user.id]
    ),
    db.query(
      'SELECT activity_id FROM saved_activities WHERE user_id = $1 ORDER BY saved_at',
      [req.user.id]
    ),
  ]);
  res.json({
    logs: logs.rows.map(logToJson),
    saved: saved.rows.map((r) => r.activity_id),
  });
}

// PUT /api/activities/logs/:id
async function upsertLog(req, res) {
  const id = v.recordId(req.params.id);
  const d = v.activityLog(req.body);

  const { rows } = await db.query(
    `INSERT INTO activity_logs
       (user_id, id, activity_id, mood_entry_id, status, started_at, completed_at,
        after_feeling, after_note, created_at, updated_at)
     VALUES ($1, $2, $3, $4, $5, $6::timestamptz, $7::timestamptz, $8, $9,
             COALESCE($10::timestamptz, NOW()), COALESCE($11::timestamptz, NOW()))
     ON CONFLICT (user_id, id) DO UPDATE SET
       status        = EXCLUDED.status,
       started_at    = EXCLUDED.started_at,
       completed_at  = EXCLUDED.completed_at,
       after_feeling = EXCLUDED.after_feeling,
       after_note    = EXCLUDED.after_note,
       updated_at    = EXCLUDED.updated_at
     RETURNING ${LOG_COLUMNS}, (xmax = 0) AS inserted`,
    [req.user.id, id, d.activityId, d.moodEntryId, d.status, d.startedAt,
     d.completedAt, d.afterFeeling, d.afterNote, d.createdAt, d.updatedAt]
  );
  res.status(rows[0].inserted ? 201 : 200).json({ log: logToJson(rows[0]) });
}

// GET /api/activities/saved   -> ['breathing', 'walk', ...]
async function listSaved(req, res) {
  const { rows } = await db.query(
    'SELECT activity_id FROM saved_activities WHERE user_id = $1 ORDER BY saved_at',
    [req.user.id]
  );
  res.json({ saved: rows.map((r) => r.activity_id) });
}

// DELETE /api/activities/logs/:id   -> hapus satu catatan aktivitas
async function removeLog(req, res) {
  const id = v.recordId(req.params.id);
  const r = await db.query('DELETE FROM activity_logs WHERE user_id = $1 AND id = $2', [
    req.user.id,
    id,
  ]);
  res.json({ deleted: r.rowCount });
}

// PUT /api/activities/saved/:activityId     -> tandai tersimpan (aman diulang)
async function save(req, res) {
  const activityId = v.activityId(req.params.activityId);
  await db.query(
    `INSERT INTO saved_activities (user_id, activity_id) VALUES ($1, $2)
     ON CONFLICT (user_id, activity_id) DO NOTHING`,
    [req.user.id, activityId]
  );
  res.json({ activityId, saved: true });
}

// DELETE /api/activities/saved/:activityId  -> batalkan tersimpan
async function unsave(req, res) {
  const activityId = v.activityId(req.params.activityId);
  await db.query('DELETE FROM saved_activities WHERE user_id = $1 AND activity_id = $2', [
    req.user.id,
    activityId,
  ]);
  res.json({ activityId, saved: false });
}

// DELETE /api/activities  -> hapus semua riwayat dan daftar tersimpan
async function removeAll(req, res) {
  await db.withTransaction(async (tx) => {
    await tx.query('DELETE FROM activity_logs WHERE user_id = $1', [req.user.id]);
    await tx.query('DELETE FROM saved_activities WHERE user_id = $1', [req.user.id]);
  });
  res.json({ message: 'Riwayat aktivitas dihapus.' });
}

module.exports = { list, listSaved, removeLog, upsertLog, save, unsave, removeAll };
