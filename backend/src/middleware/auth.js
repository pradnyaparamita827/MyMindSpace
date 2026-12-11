// "Penjaga pintu": dipasang di route yang hanya boleh diakses setelah login.
// Jika token valid, data pengguna ditaruh di req.user dan request dilanjutkan.
const db = require('../config/db');
const AppError = require('../utils/AppError');
const { verify } = require('../utils/token');

module.exports = async function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  const [scheme, token] = header.split(' ');
  if (scheme !== 'Bearer' || !token) {
    throw new AppError(401, 'Silakan masuk terlebih dahulu.');
  }

  let payload;
  try {
    payload = verify(token);
  } catch (err) {
    if (err.name === 'TokenExpiredError') {
      throw new AppError(401, 'Sesi berakhir. Silakan masuk lagi.');
    }
    throw new AppError(401, 'Token tidak valid. Silakan masuk lagi.');
  }

  // Satu query: akunnya masih ada? tokennya belum di-logout?
  // (Token lama tanpa jti tidak bisa dibatalkan, tetapi tetap kedaluwarsa sendiri.)
  const { rows } = await db.query(
    `SELECT u.id, u.name, u.email,
            EXISTS (SELECT 1 FROM revoked_tokens r WHERE r.jti = $2) AS revoked
       FROM users u WHERE u.id = $1`,
    [payload.sub, payload.jti ?? null]
  );
  if (rows.length === 0) {
    throw new AppError(401, 'Akun tidak ditemukan. Silakan masuk lagi.');
  }
  if (rows[0].revoked) {
    throw new AppError(401, 'Sesi sudah berakhir. Silakan masuk lagi.');
  }

  const { revoked, ...user } = rows[0];
  req.user = user;
  req.token = { jti: payload.jti ?? null, exp: payload.exp };
  next();
};
