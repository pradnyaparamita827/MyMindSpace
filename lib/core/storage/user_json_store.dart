import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kegagalan menulis ke penyimpanan lokal.
class StorageException implements Exception {
  const StorageException([this.message = 'Data gagal disimpan di perangkat.']);
  final String message;
  @override
  String toString() => message;
}

/// Penyimpanan JSON lokal per akun (SharedPreferences).
/// Kunci: `<namespace>_<email>`, sehingga data satu akun tidak tercampur dengan akun lain.
class UserJsonStore {
  UserJsonStore(this.namespace);

  final String namespace;
  String? _userKey;

  /// Akun aktif. null = belum ada sesi (tidak membaca/menulis apa pun).
  void setUser(String? userKey) => _userKey = userKey?.trim().toLowerCase();

  bool get hasUser => _userKey != null;

  String get _key => '${namespace}_$_userKey';

  /// Membaca JSON milik akun aktif. null jika belum ada atau data rusak.
  Future<Object?> read() async {
    if (_userKey == null) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      return jsonDecode(raw);
    } catch (e) {
      debugPrint('UserJsonStore: $e');
      return null;
    }
  }

  /// Menulis JSON untuk akun aktif. Melempar [StorageException] jika gagal
  /// agar ViewModel dapat menampilkan pesan yang jelas.
  Future<void> write(Object json) async {
    if (_userKey == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.setString(_key, jsonEncode(json));
      if (!ok) throw const StorageException();
    } on StorageException {
      rethrow;
    } catch (e) {
      debugPrint('UserJsonStore: $e');
      throw const StorageException();
    }
  }
}
