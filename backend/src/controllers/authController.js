// Logika untuk register, login, profil, dan hapus akun.
// Bentuk data pengguna yang dikirim ke Flutter sama dengan AppUser: id, name, email.
const bcrypt = require('bcryptjs');
const db = require('../config/db');
const AppError = require('../utils/AppError');
const validators = require('../utils/validators');
const { sign } = require('../utils/token');

const SALT_ROUNDS = 10; // makin besar makin aman tapi makin lambat

// Hash palsu untuk menyamakan waktu respons saat email tidak ditemukan,
// supaya penyerang tidak bisa menebak email mana yang terdaftar dari kecepatan respons.
const DUMMY_HASH = bcrypt.hashSync('dummy-password', SALT_ROUNDS);

function publicUser(row) {
  return { id: row.id, name: row.name, email: row.email };
}

// POST /api/auth/register  { name, email, password }
async function register(req, res) {
  const { name, email, password } = req.body ?? {};
  const error =
    validators.name(name) || validators.email(email) || validators.password(password);
  if (error) throw new AppError(400, error);

  const cleanEmail = email.trim().toLowerCase();
  const passwordHash = await bcrypt.hash(password, SALT_ROUNDS);

  try {
    const { rows } = await db.query(
      `INSERT INTO users (name, email, password_hash)
       VALUES ($1, $2, $3)
       RETURNING id, name, email`,
      [name.trim(), cleanEmail, passwordHash]
    );
    res.status(201).json({ user: publicUser(rows[0]), token: sign(rows[0].id) });
  } catch (err) {
    // 23505 = pelanggaran UNIQUE (email sudah ada)
    if (err.code === '23505') {
      throw new AppError(
        409,
        'Email ini sudah terdaftar. Coba masuk atau gunakan email lain.'
      );
    }
    throw err;
  }
}

// POST /api/auth/login  { email, password }
async function login(req, res) {
  const { email, password } = req.body ?? {};
  if (validators.email(email)) throw new AppError(400, 'Format email belum benar.');
  if (typeof password !== 'string' || !password) {
    throw new AppError(400, 'Password wajib diisi.');
  }

  const { rows } = await db.query(
    'SELECT id, name, email, password_hash FROM users WHERE LOWER(email) = $1',
    [email.trim().toLowerCase()]
  );
  const user = rows[0];

  const ok = await bcrypt.compare(password, user ? user.password_hash : DUMMY_HASH);
  if (!user || !ok) throw new AppError(401, 'Email atau password salah.');

  res.json({ user: publicUser(user), token: sign(user.id) });
}

// GET /api/auth/me   (butuh token)
// Dipakai Flutter untuk memulihkan sesi saat aplikasi dibuka (restoreSession).
async function getMe(req, res) {
  res.json({ user: publicUser(req.user) });
}

// PATCH /api/auth/me  { name }   (butuh token)
async function updateMe(req, res) {
  const { name } = req.body ?? {};
  const error = validators.name(name);
  if (error) throw new AppError(400, error);

  const { rows } = await db.query(
    'UPDATE users SET name = $1 WHERE id = $2 RETURNING id, name, email',
    [name.trim(), req.user.id]
  );
  res.json({ user: publicUser(rows[0]) });
}

// DELETE /api/auth/me   (butuh token)
// Semua data milik pengguna ikut terhapus (ON DELETE CASCADE di schema.sql).
async function deleteMe(req, res) {
  await db.query('DELETE FROM users WHERE id = $1', [req.user.id]);
  res.json({ message: 'Akun berhasil dihapus.' });
}

// POST /api/auth/logout   (butuh token)
// Membatalkan token ini di server, sehingga tidak bisa dipakai lagi walaupun
// ada yang menyalinnya. Token di perangkat lain TIDAK ikut dibatalkan.
async function logout(req, res) {
  const { jti, exp } = req.token;
  if (jti) {
    await db.withTransaction(async (tx) => {
      await tx.query(
        `INSERT INTO revoked_tokens (jti, expires_at) VALUES ($1, to_timestamp($2))
         ON CONFLICT (jti) DO NOTHING`,
        [jti, exp]
      );
      // Rapikan token yang memang sudah kedaluwarsa.
      await tx.query('DELETE FROM revoked_tokens WHERE expires_at < NOW()');
    });
  }
  res.json({ message: 'Berhasil keluar.' });
}

module.exports = { register, login, getMe, updateMe, deleteMe, logout };
