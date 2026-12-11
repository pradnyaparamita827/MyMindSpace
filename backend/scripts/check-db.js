// Memeriksa database: `npm run db:check`
// Menampilkan tabel, jumlah baris, dan apakah schema sudah versi terbaru.
const { pool, checkSchema } = require('../src/config/db');

const TABLES = [
  'users', 'mood_entries', 'journals', 'reflections',
  'reminders', 'activity_logs', 'saved_activities', 'revoked_tokens',
];

async function main() {
  const info = await pool.query('SELECT current_database() AS db, version() AS versi');
  console.log(`Database: ${info.rows[0].db}`);
  console.log(info.rows[0].versi.split(',')[0]);

  const rows = [];
  for (const table of TABLES) {
    try {
      const cols = await pool.query(
        `SELECT COUNT(*)::int AS n FROM information_schema.columns
          WHERE table_schema = 'public' AND table_name = $1`,
        [table]
      );
      if (cols.rows[0].n === 0) {
        rows.push({ tabel: table, kolom: '-', baris: 'TIDAK ADA' });
        continue;
      }
      const count = await pool.query(`SELECT COUNT(*)::int AS n FROM ${table}`);
      rows.push({ tabel: table, kolom: cols.rows[0].n, baris: count.rows[0].n });
    } catch (err) {
      rows.push({ tabel: table, kolom: '-', baris: `ERROR: ${err.message}` });
    }
  }
  console.table(rows);

  const problem = await checkSchema();
  if (problem) {
    console.error(`MASALAH: ${problem}`);
    process.exitCode = 1;
  } else {
    console.log('Schema OK (versi 2, semua tabel tersedia).');
  }

  // Data yang tidak mungkin ada bila relasi user_id benar (harusnya selalu 0).
  const orphans = await pool.query(`
    SELECT (SELECT COUNT(*) FROM mood_entries m WHERE NOT EXISTS (SELECT 1 FROM users u WHERE u.id = m.user_id))::int AS mood_tanpa_user,
           (SELECT COUNT(*) FROM journals j WHERE NOT EXISTS (SELECT 1 FROM users u WHERE u.id = j.user_id))::int AS jurnal_tanpa_user`);
  console.log('Data yatim (harus 0):', orphans.rows[0]);
}

main()
  .catch((err) => {
    console.error('Gagal terhubung:', err.message);
    process.exitCode = 1;
  })
  .finally(() => pool.end());
