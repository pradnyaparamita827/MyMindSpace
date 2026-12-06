// Memindahkan database lama (schema versi 1, id bertipe UUID) ke versi 2:
//   npm run db:migrate
//
// Kenapa perlu: di versi 1 id catatan bertipe UUID, sedangkan aplikasi Flutter
// membuat id berupa teks ('daily_20261130', ...). Karena itu tabel-tabel data
// tidak pernah bisa menerima mood/jurnal dari aplikasi.
//
// Yang dilakukan: menghapus dan membuat ulang tabel mood_entries, activity_logs,
// journals, reflections. Tabel users (akun), reminders, saved_activities TIDAK disentuh.
// Karena belum ada endpoint yang menulis ke tabel itu di versi 1, biasanya semuanya
// masih kosong. Kalau ternyata ada isinya, script berhenti kecuali dijalankan dengan
// --force (data di tabel itu akan hilang).
const fs = require('fs');
const path = require('path');
const { pool } = require('../src/config/db');

const DATA_TABLES = ['mood_entries', 'activity_logs', 'journals', 'reflections'];
const force = process.argv.includes('--force');

async function main() {
  const schema = fs.readFileSync(path.join(__dirname, '../database/schema.sql'), 'utf8');

  const { rows } = await pool.query(
    `SELECT table_name, data_type FROM information_schema.columns
      WHERE table_schema = 'public' AND column_name = 'id' AND table_name = ANY($1)`,
    [DATA_TABLES]
  );
  const legacy = rows.filter((r) => r.data_type === 'uuid').map((r) => r.table_name);

  if (legacy.length === 0) {
    await pool.query(schema);
    console.log('Schema sudah versi 2 (atau tabel belum ada). schema.sql dijalankan, selesai.');
    return;
  }

  console.log(`Schema lama terdeteksi pada: ${legacy.join(', ')}`);
  const withData = [];
  for (const table of legacy) {
    const { rows: c } = await pool.query(`SELECT COUNT(*)::int AS n FROM ${table}`);
    if (c[0].n > 0) withData.push(`${table} (${c[0].n} baris)`);
  }
  if (withData.length > 0 && !force) {
    console.error(`Berhenti: tabel ini berisi data: ${withData.join(', ')}.`);
    console.error('Cadangkan dulu bila perlu, lalu jalankan: npm run db:migrate -- --force');
    process.exitCode = 1;
    return;
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query(`DROP TABLE IF EXISTS ${DATA_TABLES.join(', ')} CASCADE`);
    await client.query(schema);
    await client.query('COMMIT');
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
  console.log('Migrasi selesai: tabel data kini memakai id teks dan primary key (user_id, id).');
}

main()
  .catch((err) => {
    console.error('Migrasi gagal:', err.message);
    process.exitCode = 1;
  })
  .finally(() => pool.end());
