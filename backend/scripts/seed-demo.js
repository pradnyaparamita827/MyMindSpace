// Membuat akun demo + data contoh di database: `npm run db:seed-demo`
// Dipakai tombol "Coba akun demo" di layar login Flutter.
// Aman dijalankan berulang kali (tidak membuat dobel, tidak menimpa data).
// (Server juga membuat akun demo otomatis saat menyala.)
const { pool } = require('../src/config/db');
const demo = require('../src/services/demoService');

async function main() {
  process.env.ENABLE_DEMO_ACCOUNT = 'true'; // script ini memang khusus untuk demo
  const userId = await demo.ensureDemoUser();
  const seeded = await demo.seedDemoData(userId);
  console.log('Akun demo siap.');
  console.log(
    `Data contoh baru: ${seeded.moods} mood, ${seeded.journals} jurnal, ${seeded.reflections} refleksi ` +
      '(0 berarti sudah ada sebelumnya).'
  );
  console.log(`Email: ${demo.DEMO.email} | Password: ${demo.DEMO.password}`);
}

main()
  .catch((err) => {
    console.error('Gagal menyiapkan akun demo:', err.message);
    process.exitCode = 1;
  })
  .finally(() => pool.end());
