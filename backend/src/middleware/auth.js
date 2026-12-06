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
  } catch {
    throw new AppError(401, 'Sesi berakhir. Silakan masuk lagi.');
  }

  // Pastikan akunnya masih ada (misalnya belum dihapus).
  const { rows } = await db.query(
    'SELECT id, name, email FROM users WHERE id = $1',
    [payload.sub]
  );
  if (rows.length === 0) {
    throw new AppError(401, 'Akun tidak ditemukan. Silakan masuk lagi.');
  }

  req.user = rows[0];
  next();
};
