// Menjalankan database/schema.sql lewat terminal: `npm run db:init`
// (Alternatif dari membuka Query Tool di pgAdmin.)
const fs = require('fs');
const path = require('path');
const { pool, checkSchema } = require('../src/config/db');

async function main() {
  const sql = fs.readFileSync(path.join(__dirname, '../database/schema.sql'), 'utf8');
  await pool.query(sql);
  console.log('schema.sql berhasil dijalankan.');

  // `CREATE TABLE IF NOT EXISTS` tidak mengubah tabel lama, jadi periksa hasilnya.
  const problem = await checkSchema();
  if (problem) {
    console.warn(`PERHATIAN: ${problem}`);
    process.exitCode = 1;
  }
}

main()
  .catch((err) => {
    console.error('Gagal menjalankan schema.sql:', err.message);
    process.exitCode = 1;
  })
  .finally(() => pool.end());
