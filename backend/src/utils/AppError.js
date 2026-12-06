// Error yang membawa kode status HTTP.
// Contoh: throw new AppError(409, 'Email sudah terdaftar.');
class AppError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

module.exports = AppError;
