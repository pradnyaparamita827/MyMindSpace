// Titik masuk backend: `npm run dev` menjalankan file ini.
require('dotenv').config({ quiet: true });
const app = require('./app');
const db = require('./config/db');
const demo = require('./services/demoService');

const PORT = process.env.PORT || 3000;

async function start() {
  if (!process.env.JWT_SECRET || process.env.JWT_SECRET.length < 16) {
    console.error('JWT_SECRET belum diisi (minimal 16 karakter) di file .env.');
    console.error('Buat dengan: node -e "console.log(require(\'crypto\').randomBytes(32).toString(\'hex\'))"');
    process.exit(1);
  }
  try {
    const info = await db.testConnection();
    console.log(`Database terhubung: ${info.db}`);
  } catch (err) {
    console.error('Gagal terhubung ke database:', err.message);
    console.error('Cek isi file .env dan pastikan PostgreSQL sedang berjalan.');
    process.exit(1);
  }

  // Pastikan tabel sudah dibuat dengan schema versi 2. Kalau tidak, semua
  // data dari aplikasi akan ditolak, jadi lebih baik berhenti dengan pesan jelas.
  try {
    const problem = await db.checkSchema();
    if (problem) {
      console.error(problem);
      process.exit(1);
    }
  } catch (err) {
    console.error('Gagal memeriksa tabel database:', err.message);
    process.exit(1);
  }

  // Akun demo (tombol "Coba akun demo" di Flutter) dibuat otomatis jika belum ada.
  try {
    if (await demo.ensureDemoUser()) console.log(`Akun demo siap: ${demo.DEMO.email}`);
  } catch (err) {
    console.error('Akun demo gagal dibuat (server tetap berjalan):', err.message);
  }

  app.listen(PORT, () => {
    console.log(`Server berjalan di http://localhost:${PORT}`);
  });
}

start();
