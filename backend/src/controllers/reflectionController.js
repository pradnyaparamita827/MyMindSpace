// CRUD refleksi harian -> tabel reflections.
// Bentuk JSON sama dengan ReflectionRepository._toJson.
const db = require('../config/db');
const v = require('../utils/dataValidators');
const firstOrNotFound = require('../utils/notFound');

const COLUMNS = `id, question_id, question, answer, date_key, created_at, updated_at`;

function toJson(r) {
  return {
    id: r.id,
    questionId: r.question_id,
    question: r.question,
    answer: r.answer,
    dateKey: r.date_key,
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}

// GET /api/reflections
async function list(req, res) {
  const { rows } = await db.query(
    `SELECT ${COLUMNS} FROM reflections
      WHERE user_id = $1
      ORDER BY created_at DESC, id DESC`,
    [req.user.id]
  );
  res.json({ reflections: rows.map(toJson) });
}

// GET /api/reflections/:id   -> satu data (404 bila tidak ada / bukan milik akun ini)
async function getOne(req, res) {
  const id = v.recordId(req.params.id);
  const result = await db.query(
    `SELECT ${COLUMNS} FROM reflections WHERE user_id = $1 AND id = $2`,
    [req.user.id, id]
  );
  res.json({ reflection: toJson(firstOrNotFound(result, 'Refleksi')) });
}

// PUT /api/reflections/:id
async function upsert(req, res) {
  const id = v.recordId(req.params.id);
  const d = v.reflection(req.body);

  const { rows } = await db.query(
    `INSERT INTO reflections
       (user_id, id, question_id, question, answer, date_key, created_at, updated_at)
     VALUES ($1, $2, $3, $4, $5, $6::date,
             COALESCE($7::timestamptz, NOW()), COALESCE($8::timestamptz, NOW()))
     ON CONFLICT (user_id, id) DO UPDATE SET
       answer     = EXCLUDED.answer,
       updated_at = EXCLUDED.updated_at
     RETURNING ${COLUMNS}, (xmax = 0) AS inserted`,
    [req.user.id, id, d.questionId, d.question, d.answer, d.dateKey,
     d.createdAt, d.updatedAt]
  );
  res.status(rows[0].inserted ? 201 : 200).json({ reflection: toJson(rows[0]) });
}

// DELETE /api/reflections/:id
async function remove(req, res) {
  const id = v.recordId(req.params.id);
  const r = await db.query('DELETE FROM reflections WHERE user_id = $1 AND id = $2', [
    req.user.id,
    id,
  ]);
  res.json({ deleted: r.rowCount });
}

// DELETE /api/reflections
async function removeAll(req, res) {
  const r = await db.query('DELETE FROM reflections WHERE user_id = $1', [req.user.id]);
  res.json({ deleted: r.rowCount });
}

module.exports = { list, getOne, upsert, remove, removeAll };
