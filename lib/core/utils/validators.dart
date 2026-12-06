class Validators {
  static String? name(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Nama wajib diisi.';
    if (t.length < 2) return 'Nama minimal 2 karakter.';
    if (t.length > 50) return 'Nama maksimal 50 karakter.';
    return null;
  }

  static String? email(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return 'Email wajib diisi.';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
    return ok ? null : 'Format email belum benar. Contoh: nama@email.com';
  }

  static String? password(String? v) {
    final t = v ?? '';
    if (t.isEmpty) return 'Password wajib diisi.';
    if (t.length < 6) return 'Password minimal 6 karakter.';
    return null;
  }

  static String? confirmPassword(String? v, String original) {
    if ((v ?? '').isEmpty) return 'Ulangi password kamu.';
    return v == original ? null : 'Password tidak sama.';
  }
}
