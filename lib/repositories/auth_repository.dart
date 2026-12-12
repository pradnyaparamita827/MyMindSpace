import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/validators.dart';
import '../models/app_user.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
}

/// Akun yang tersimpan di perangkat. Password TIDAK disimpan; yang disimpan
/// hanya salt acak dan hash-nya.
class _Account {
  _Account({
    required this.id,
    required this.name,
    required this.email,
    required this.salt,
    required this.hash,
  });

  final String id;
  String name;
  final String email;
  final String salt;
  final String hash;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'salt': salt,
    'hash': hash,
  };

  factory _Account.fromJson(Map<String, dynamic> m) => _Account(
    id: m['id'] as String,
    name: m['name'] as String,
    email: m['email'] as String,
    salt: m['salt'] as String,
    hash: m['hash'] as String,
  );
}

/// Autentikasi LOKAL (di perangkat) sebagai pengganti sementara.
///
/// - Akun dan sesi login disimpan di SharedPreferences.
/// - Password di-hash dengan salt (SHA-256 berulang), tidak pernah disimpan sebagai teks.
/// - Ini BUKAN pengganti keamanan server. Untuk produksi, isi class ini dengan
///   Firebase Authentication tanpa mengubah nama method agar ViewModel tetap sama.
class AuthRepository {
  static const demoEmail = 'demo@mymindspace.com';
  static const demoPassword = '123456';

  static const _accountsKey = 'auth_accounts_v1';
  static const _sessionKey = 'auth_session_email_v1';
  static const _hashRounds = 5000;

  Map<String, _Account>? _accounts;

  Future<void> _delay() =>
      Future<void>.delayed(const Duration(milliseconds: 350));

  AppUser _toUser(_Account a) =>
      AppUser(id: a.id, name: a.name, email: a.email);

  // ---------- hashing ----------
  static String _newSalt() {
    final rnd = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => rnd.nextInt(256)));
  }

  static String _hash(String password, String salt) {
    var digest = sha256.convert(utf8.encode('$salt:$password'));
    for (var i = 0; i < _hashRounds; i++) {
      digest = sha256.convert([...digest.bytes, ...utf8.encode(salt)]);
    }
    return digest.toString();
  }

  // ---------- penyimpanan ----------
  Future<Map<String, _Account>> _load() async {
    final cached = _accounts;
    if (cached != null) return cached;
    final map = <String, _Account>{};
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_accountsKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        decoded.forEach((email, value) {
          map[email] = _Account.fromJson(
            Map<String, dynamic>.from(value as Map),
          );
        });
      }
    } catch (_) {
      map.clear();
    }
    // Akun demo selalu tersedia (password demo bersifat publik).
    if (!map.containsKey(demoEmail)) {
      final salt = _newSalt();
      map[demoEmail] = _Account(
        id: 'demo-user',
        name: 'Rina',
        email: demoEmail,
        salt: salt,
        hash: _hash(demoPassword, salt),
      );
    }
    _accounts = map;
    return map;
  }

  Future<void> _save(Map<String, _Account> accounts) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.setString(
        _accountsKey,
        jsonEncode(accounts.map((k, v) => MapEntry(k, v.toJson()))),
      );
      if (!ok) {
        throw const AuthException('Data akun gagal disimpan di perangkat.');
      }
    } on AuthException {
      rethrow;
    } catch (_) {
      throw const AuthException('Data akun gagal disimpan di perangkat.');
    }
  }

  Future<void> _setSession(String? email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (email == null) {
        await prefs.remove(_sessionKey);
      } else {
        await prefs.setString(_sessionKey, email);
      }
    } catch (_) {
      // Sesi gagal disimpan: pengguna hanya perlu login lagi nanti.
    }
  }

  // ---------- API (nama method dipertahankan) ----------

  /// Memulihkan sesi login yang tersimpan. null jika tidak ada sesi.
  Future<AppUser?> restoreSession() async {
    final accounts = await _load();
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString(_sessionKey);
      if (email == null) return null;
      final account = accounts[email];
      return account == null ? null : _toUser(account);
    } catch (_) {
      return null;
    }
  }

  Future<AppUser> login(String email, String password) async {
    await _delay();
    final key = email.trim().toLowerCase();
    if (Validators.email(key) != null) {
      throw const AuthException('Format email belum benar.');
    }
    final accounts = await _load();
    final account = accounts[key];
    if (account == null) {
      throw const AuthException('Akun dengan email ini tidak ditemukan.');
    }
    if (_hash(password, account.salt) != account.hash) {
      throw const AuthException('Password salah. Coba lagi.');
    }
    await _setSession(key);
    return _toUser(account);
  }

  Future<AppUser> register(String name, String email, String password) async {
    await _delay();
    final key = email.trim().toLowerCase();
    if (Validators.email(key) != null) {
      throw const AuthException('Format email belum benar.');
    }
    if (Validators.password(password) != null) {
      throw const AuthException('Password minimal 6 karakter.');
    }
    final accounts = await _load();
    if (accounts.containsKey(key)) {
      throw const AuthException(
        'Email ini sudah terdaftar. Coba masuk atau gunakan email lain.',
      );
    }
    final salt = _newSalt();
    final account = _Account(
      id: 'user-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      email: key,
      salt: salt,
      hash: _hash(password, salt),
    );
    accounts[key] = account;
    await _save(accounts);
    await _setSession(key);
    return _toUser(account);
  }

  Future<AppUser> updateName(String userId, String name) async {
    await _delay();
    final accounts = await _load();
    final account = accounts.values.firstWhere(
      (a) => a.id == userId,
      orElse: () => throw const AuthException('Akun tidak ditemukan.'),
    );
    account.name = name.trim();
    await _save(accounts);
    return _toUser(account);
  }

  Future<void> deleteAccount(String userId) async {
    await _delay();
    final accounts = await _load();
    accounts.removeWhere((_, a) => a.id == userId);
    await _save(accounts);
    await _setSession(null);
  }

  /// Reset password lewat email butuh layanan akun online (Firebase Auth).
  /// Selama belum terhubung, kita jujur kepada pengguna dan tidak berpura-pura
  /// mengirim email.
  static const supportsPasswordReset = false;

  Future<void> sendPasswordReset(String email) async {
    await _delay();
    if (!supportsPasswordReset) {
      throw const AuthException(
        'Reset password lewat email belum tersedia di versi ini. '
        'Fitur ini aktif setelah layanan akun online terhubung.',
      );
    }
  }

  /// Menghapus sesi aktif (akun tetap ada).
  Future<void> logout() async {
    await _setSession(null);
  }
}
