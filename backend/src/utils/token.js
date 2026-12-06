// Membuat & memeriksa JWT (token login).
// Token = "kartu identitas" yang ditandatangani server. Flutter menyimpannya
// lalu mengirimnya di setiap request: Authorization: Bearer <token>
const jwt = require('jsonwebtoken');

function sign(userId) {
  return jwt.sign({ sub: userId }, process.env.JWT_SECRET, {
    algorithm: 'HS256',
    expiresIn: process.env.JWT_EXPIRES_IN || '7d',
  });
}

// Mengembalikan payload jika valid; melempar error jika palsu/kedaluwarsa.
function verify(token) {
  // Hanya terima HS256, supaya token dengan algoritma lain (mis. "none") ditolak.
  return jwt.verify(token, process.env.JWT_SECRET, { algorithms: ['HS256'] });
}

module.exports = { sign, verify };
