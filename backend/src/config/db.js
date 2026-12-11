// Koneksi ke PostgreSQL. File ini dipakai oleh semua bagian backend.
require('dotenv').config({ quiet: true }); // baca file .env -> process.env
const { Pool, types } = require('pg');

// Kolom bertipe DATE (OID 1082) secara bawaan diubah pg menjadi objek Date
// JavaScript, dan itu bisa bergeser sehari karena zona waktu.
// Aplikasi Flutter memakai dateKey berbentuk teks "2026-11-23", jadi kita
// minta pg mengembalikan teks apa adanya.
types.setTypeParser(1082, (value) => value);

// Pool = kumpulan koneksi yang dipakai ulang (lebih cepat daripada
// membuka koneksi baru untuk setiap request).
const pool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT) || 5432,
  database: process.env.DB_NAME || 'mymindspace',
  user: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD,
});

// Pembungkus kecil supaya di tempat lain cukup: db.query('SELECT ...', [param])
const query = (text, params) => pool.query(text, params);

// Dipakai saat server menyala untuk memastikan database benar-benar terhubung.
async function testConnection() {
  const result = await pool.query('SELECT NOW() AS now, current_database() AS db');
  return result.rows[0];
}

// Menjalankan beberapa query sebagai SATU kesatuan: kalau salah satu gagal,
// semuanya dibatalkan (ROLLBACK). Contoh:
//   await db.withTransaction(async (tx) => {
//     await tx.query('UPDATE ...');
//     await tx.query('DELETE ...');
//   });
async function withTransaction(fn) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const result = await fn(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    try {
      await client.query('ROLLBACK');
    } catch {
      // koneksi sudah putus; error aslinya yang penting
    }
    throw err;
  } finally {
    client.release();
  }
}

// Memeriksa bahwa tabel-tabel sudah dibuat dengan schema versi 2.
// Mengembalikan null jika sudah benar, atau teks petunjuk jika belum.
// (Versi 1 memakai UUID untuk id catatan, dan itu membuat semua data dari
// aplikasi Flutter ditolak.)
const REQUIRED_TABLES = [
  'users', 'mood_entries', 'activity_logs', 'saved_activities',
  'journals', 'reflections', 'reminders', 'revoked_tokens',
];

async function checkSchema() {
  const { rows } = await pool.query(
    `SELECT table_name, column_name, data_type
       FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = ANY($1)`,
    [REQUIRED_TABLES]
  );
  const present = new Set(rows.map((r) => r.table_name));
  const missing = REQUIRED_TABLES.filter((t) => !present.has(t));
  if (missing.length > 0) {
    return `Tabel belum lengkap (kurang: ${missing.join(', ')}). Jalankan: npm run db:init`;
  }
  const legacy = rows.some(
    (r) => r.column_name === 'id' && r.data_type === 'uuid' && r.table_name !== 'users'
  );
  if (legacy) {
    return 'Schema database masih versi lama (id bertipe UUID). Jalankan: npm run db:migrate';
  }
  return null;
}

module.exports = { pool, query, testConnection, withTransaction, checkSchema };
