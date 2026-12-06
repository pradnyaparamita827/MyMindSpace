// Aturan validasi yang SAMA dengan lib/core/utils/validators.dart di Flutter.
// Server tetap wajib memeriksa ulang, karena request bisa datang dari
// mana saja (bukan hanya dari aplikasimu).
// Setiap fungsi mengembalikan pesan error (string) atau null jika valid.

function name(v) {
  const t = typeof v === 'string' ? v.trim() : '';
  if (!t) return 'Nama wajib diisi.';
  if (t.length < 2) return 'Nama minimal 2 karakter.';
  if (t.length > 50) return 'Nama maksimal 50 karakter.';
  return null;
}

function email(v) {
  const t = typeof v === 'string' ? v.trim() : '';
  if (!t) return 'Email wajib diisi.';
  if (t.length > 255 || !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(t)) {
    return 'Format email belum benar. Contoh: nama@email.com';
  }
  return null;
}

function password(v) {
  if (typeof v !== 'string' || v.length === 0) return 'Password wajib diisi.';
  if (v.length < 6) return 'Password minimal 6 karakter.';
  // bcrypt hanya membaca 72 byte pertama, jadi kita batasi.
  if (Buffer.byteLength(v, 'utf8') > 72) return 'Password maksimal 72 karakter.';
  return null;
}

module.exports = { name, email, password };
