// Menyusun aplikasi Express (middleware + route).
// Dipisah dari server.js supaya mudah diuji nanti.
const express = require('express');
const cors = require('cors');
const db = require('./config/db');
const { securityHeaders, corsOptions } = require('./middleware/security');
const authRoutes = require('./routes/authRoutes');
const moodRoutes = require('./routes/moodRoutes');
const journalRoutes = require('./routes/journalRoutes');
const reflectionRoutes = require('./routes/reflectionRoutes');
const reminderRoutes = require('./routes/reminderRoutes');
const activityRoutes = require('./routes/activityRoutes');
const demoRoutes = require('./routes/demoRoutes');

const app = express();

app.disable('x-powered-by');
// Di belakang proxy/hosting (Nginx, Render, dll.) isi TRUST_PROXY=1 agar alamat IP
// pengguna terbaca benar oleh pembatas request.
if (process.env.TRUST_PROXY) app.set('trust proxy', Number(process.env.TRUST_PROXY) || 1);

app.use(securityHeaders);
app.use(cors(corsOptions()));       // dibatasi, lihat middleware/security.js
app.use(express.json({ limit: '100kb' })); // baca body request berformat JSON

// Route percobaan: memastikan server, database, dan schema tabel siap.
app.get('/api/health', async (req, res) => {
  try {
    const info = await db.testConnection();
    const schemaProblem = await db.checkSchema();
    if (schemaProblem) {
      return res.status(500).json({ status: 'error', database: info.db, message: schemaProblem });
    }
    res.json({ status: 'ok', database: info.db, serverTime: info.now });
  } catch (err) {
    console.error(err);
    res.status(500).json({ status: 'error', message: 'Database tidak terhubung.' });
  }
});

// ---------- Route API ----------
app.use('/api/auth', authRoutes);
app.use('/api/moods', moodRoutes);
app.use('/api/journals', journalRoutes);
app.use('/api/reflections', reflectionRoutes);
app.use('/api/reminder', reminderRoutes);
app.use('/api/activities', activityRoutes);
app.use('/api/demo', demoRoutes);

// Route yang tidak ada
app.use((req, res) => {
  res.status(404).json({ message: 'Route tidak ditemukan.' });
});

// Penangkap error terakhir. Express 5 otomatis mengirim error dari fungsi
// async ke sini, jadi controller cukup `throw new AppError(...)`.
// eslint-disable-next-line no-unused-vars
app.use((err, req, res, next) => {
  // JSON di body request rusak
  if (err.type === 'entity.parse.failed') {
    return res.status(400).json({ message: 'Format JSON tidak valid.' });
  }
  // Error yang sengaja kita lempar (AppError)
  if (err.status && err.status < 500) {
    return res.status(err.status).json({ message: err.message });
  }
  // Error dari PostgreSQL: beri pesan yang jelas, bukan "500" yang membingungkan.
  const dbError = describeDbError(err);
  if (dbError) {
    if (dbError.status >= 500) console.error(`${req.method} ${req.path} -> [${err.code}] ${err.message}`);
    return res.status(dbError.status).json({ message: dbError.message });
  }
  // Catat penyebabnya (tanpa isi request, jadi password/token tidak ikut tercatat).
  console.error(`${req.method} ${req.path} ->`, err.stack || err);
  res.status(500).json({ message: 'Terjadi kesalahan di server.' });
});

// Menerjemahkan kode error PostgreSQL ke status HTTP + pesan.
function describeDbError(err) {
  switch (err.code) {
    case '23505': // unique_violation
      if (err.constraint === 'mood_one_daily_per_day') {
        return { status: 409, message: 'Daily Check-in untuk hari ini sudah ada.' };
      }
      return { status: 409, message: 'Data ini sudah ada.' };
    case '23514': // check_violation
    case '22P02': // invalid_text_representation
    case '22007': // invalid_datetime_format
    case '22008': // datetime_field_overflow
    case '22001': // string_data_right_truncation
    case '23502': // not_null_violation
      return { status: 400, message: 'Data yang dikirim tidak valid.' };
    case '23503': // foreign_key_violation
      return { status: 409, message: 'Data terkait tidak ditemukan.' };
    case '42P01': // undefined_table
    case '42703': // undefined_column
      return {
        status: 500,
        message: 'Struktur database belum sesuai. Jalankan: npm run db:migrate',
      };
    case 'ECONNREFUSED':
    case 'ETIMEDOUT':
    case '57P01': // admin_shutdown
    case '08006': // connection_failure
      return { status: 503, message: 'Database tidak dapat dihubungi.' };
    default:
      return null;
  }
}

module.exports = app;
