import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Token gagal disimpan di penyimpanan aman perangkat.
class TokenStorageException implements Exception {
  const TokenStorageException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Tempat menyimpan token login (JWT).
///
/// Token = kunci akses ke seluruh data pengguna, jadi disimpan terenkripsi
/// (Keychain di iOS/macOS, Keystore di Android) lewat flutter_secure_storage,
/// BUKAN di SharedPreferences yang berupa berkas teks biasa.
///
/// Semua kode memakai [TokenStore.instance]; test dapat menggantinya dengan
/// [InMemoryTokenStore].
abstract class TokenStore {
  static TokenStore instance = SecureTokenStore();

  /// null = belum login / token sudah dibuang.
  Future<String?> read();

  /// Melempar [TokenStorageException] jika gagal, agar login tidak
  /// tampak berhasil padahal sesinya tidak tersimpan.
  Future<void> write(String token);

  /// Membuang token. Tidak melempar error (best effort), kegagalan dicatat.
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  final FlutterSecureStorage _storage;

  static const _key = 'auth_token_secure_v2';

  /// Kunci lama (versi sebelumnya menyimpan token di SharedPreferences).
  static const _legacyKey = 'auth_token_v1';

  @override
  Future<String?> read() async {
    try {
      final token = await _storage.read(key: _key);
      if (token != null && token.isNotEmpty) return token;
    } catch (e) {
      // Penyimpanan aman tidak bisa dibaca: anggap belum login, tetapi catat penyebabnya.
      debugPrint('TokenStore: gagal membaca token: $e');
    }
    return _migrateLegacy();
  }

  /// Pengguna yang sudah login dengan versi lama tidak perlu login ulang:
  /// token dipindah ke penyimpanan aman, lalu salinan lamanya dihapus.
  Future<String?> _migrateLegacy() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacy = prefs.getString(_legacyKey);
      if (legacy == null || legacy.isEmpty) return null;
      await write(legacy);
      await prefs.remove(_legacyKey);
      return legacy;
    } catch (e) {
      debugPrint('TokenStore: migrasi token lama gagal: $e');
      return null;
    }
  }

  @override
  Future<void> write(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } catch (e) {
      debugPrint('TokenStore: gagal menyimpan token: $e');
      throw const TokenStorageException(
        'Sesi login gagal disimpan di perangkat. Silakan coba lagi.',
      );
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (e) {
      debugPrint('TokenStore: gagal menghapus token: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyKey);
    } catch (e) {
      debugPrint('TokenStore: gagal menghapus token lama: $e');
    }
  }
}

/// Untuk test: token hanya di memori.
class InMemoryTokenStore implements TokenStore {
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}
