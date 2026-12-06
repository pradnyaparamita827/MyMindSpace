// Data contoh untuk akun demo.
const AppError = require('../utils/AppError');
const demo = require('../services/demoService');

// POST /api/demo/seed   { tzOffsetMinutes?: 420 }
// Hanya untuk akun demo. Mengisi mood, jurnal, dan refleksi contoh ke
// PostgreSQL bila masih kosong; aman dipanggil berulang kali.
async function seed(req, res) {
  if (!demo.enabled() || req.user.email.toLowerCase() !== demo.DEMO.email) {
    throw new AppError(403, 'Data contoh hanya tersedia untuk akun demo.');
  }
  let tz = req.body?.tzOffsetMinutes;
  if (tz === undefined || tz === null) {
    tz = demo.DEFAULT_TZ_OFFSET_MINUTES;
  } else if (!Number.isInteger(tz) || tz < -840 || tz > 840) {
    throw new AppError(400, 'tzOffsetMinutes harus berupa menit antara -840 dan 840.');
  }
  const seeded = await demo.seedDemoData(req.user.id, tz);
  res.json({ seeded });
}

module.exports = { seed };
