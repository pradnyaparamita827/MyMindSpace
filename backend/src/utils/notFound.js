const AppError = require('./AppError');

// Mengembalikan baris pertama, atau melempar 404 bila tidak ada.
// Karena query selalu memakai user_id dari token, data milik akun lain
// juga terlihat sebagai "tidak ditemukan" (tidak membocorkan keberadaannya).
module.exports = function firstOrNotFound(result, label) {
  if (!result.rows[0]) throw new AppError(404, `${label} tidak ditemukan.`);
  return result.rows[0];
};
