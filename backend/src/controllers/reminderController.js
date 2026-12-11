// Pengaturan pengingat -> tabel reminders (satu baris per pengguna).
// Notifikasinya sendiri tetap dijadwalkan lokal di HP.
const db = require('../config/db');
const v = require('../utils/dataValidators');

function toJson(r) {
  return { isEnabled: r.is_enabled, hour: r.hour, minute: r.minute };
}

// GET /api/reminder   -> bila belum pernah disimpan, kirim nilai bawaan aplikasi
async function get(req, res) {
  const { rows } = await db.query(
    'SELECT is_enabled, hour, minute FROM reminders WHERE user_id = $1',
    [req.user.id]
  );
  res.json({ reminder: rows[0] ? toJson(rows[0]) : { isEnabled: false, hour: 20, minute: 0 } });
}

// PUT /api/reminder  { isEnabled, hour, minute }
async function save(req, res) {
  const d = v.reminder(req.body);
  const { rows } = await db.query(
    `INSERT INTO reminders (user_id, is_enabled, hour, minute)
     VALUES ($1, $2, $3, $4)
     ON CONFLICT (user_id) DO UPDATE SET
       is_enabled = EXCLUDED.is_enabled,
       hour       = EXCLUDED.hour,
       minute     = EXCLUDED.minute
     RETURNING is_enabled, hour, minute`,
    [req.user.id, d.isEnabled, d.hour, d.minute]
  );
  res.json({ reminder: toJson(rows[0]) });
}

// DELETE /api/reminder   -> hapus pengaturan; GET berikutnya kembali ke nilai bawaan
async function remove(req, res) {
  const r = await db.query('DELETE FROM reminders WHERE user_id = $1', [req.user.id]);
  res.json({ deleted: r.rowCount });
}

module.exports = { get, save, remove };
