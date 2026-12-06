// Menampilkan daftar tabel di database: `npm run db:check`
const { pool } = require('../src/config/db');

async function main() {
  const { rows } = await pool.query(`
    SELECT table_name,
           (SELECT COUNT(*) FROM information_schema.columns c
             WHERE c.table_name = t.table_name AND c.table_schema = 'public') AS jumlah_kolom
      FROM information_schema.tables t
     WHERE table_schema = 'public'
     ORDER BY table_name`);
  if (rows.length === 0) {
    console.log('Belum ada tabel. Jalankan schema.sql dulu.');
    return;
  }
  console.table(rows);
}

main()
  .catch((err) => {
    console.error('Gagal terhubung:', err.message);
    process.exitCode = 1;
  })
  .finally(() => pool.end());
