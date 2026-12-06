import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/api_config.dart';
import '../models/app_user.dart';
import 'auth_repository.dart';

/// Error dari server yang membawa kode status HTTP (mis. 401, 409).
class _ApiException extends AuthException {
  const _ApiException(this.status, super.message);
  final int status;
}

/// Autentikasi lewat BACKEND (Node.js + PostgreSQL).
///
/// Turunan dari [AuthRepository] dengan nama method yang sama, jadi
/// AuthViewModel dan semua layar tidak perlu diubah. Yang berbeda:
/// - akun disimpan di database PostgreSQL, bukan di SharedPreferences
/// - password dikirim ke server (di-hash di sana dengan bcrypt)
/// - sesi login = token JWT yang disimpan di perangkat
///
/// [AuthRepository] lokal tetap ada (dipakai oleh test yang sudah ada).
class ApiAuthRepository extends AuthRepository {
  ApiAuthRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _tokenKey = 'auth_token_v1';
  static const _timeout = Duration(seconds: 15);

  // ---------- token ----------
  Future<String?> _readToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_tokenKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveToken(String? token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (token == null) {
        await prefs.remove(_tokenKey);
      } else {
        await prefs.setString(_tokenKey, token);
      }
    } catch (_) {
      // Token gagal disimpan: pengguna hanya perlu login lagi nanti.
    }
  }

  Future<String> _requireToken() async {
    final token = await _readToken();
    if (token == null) {
      throw const AuthException('Sesi berakhir. Silakan masuk lagi.');
    }
    return token;
  }

  // ---------- HTTP ----------
  /// Mengirim request ke backend. Mengembalikan isi JSON jika sukses (2xx),
  /// atau melempar [AuthException] berisi pesan dari server jika gagal.
  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final request = http.Request(method, Uri.parse('${ApiConfig.baseUrl}$path'))
      ..headers['Content-Type'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const AuthException('Server tidak merespons. Coba lagi sebentar.');
    } on http.ClientException {
      throw const AuthException(
        'Tidak bisa terhubung ke server. Pastikan backend sedang berjalan.',
      );
    }

    var data = <String, dynamic>{};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {
      // Isi respons bukan JSON: pakai pesan umum di bawah.
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    final message = data['message'] is String
        ? data['message'] as String
        : 'Terjadi kendala di server (${response.statusCode}).';
    throw _ApiException(response.statusCode, message);
  }

  AppUser _parseUser(Map<String, dynamic> data) {
    final u = data['user'] as Map<String, dynamic>;
    return AppUser(
      id: u['id'] as String,
      name: u['name'] as String,
      email: u['email'] as String,
    );
  }

  // ---------- API (nama method sama dengan AuthRepository lokal) ----------

  /// Memulihkan sesi dari token yang tersimpan. null jika tidak ada sesi.
  @override
  Future<AppUser?> restoreSession() async {
    final token = await _readToken();
    if (token == null) return null;
    try {
      final data = await _request('GET', '/auth/me', token: token);
      return _parseUser(data);
    } on _ApiException catch (e) {
      if (e.status == 401) {
        await _saveToken(null); // token kedaluwarsa / akun sudah dihapus
        return null;
      }
      rethrow;
    }
    // Jika server mati (error jaringan), token DIBIARKAN supaya sesi bisa
    // pulih saat server menyala lagi.
  }

  @override
  Future<AppUser> login(String email, String password) async {
    final data = await _request('POST', '/auth/login', body: {
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    await _saveToken(data['token'] as String);
    return _parseUser(data);
  }

  @override
  Future<AppUser> register(String name, String email, String password) async {
    final data = await _request('POST', '/auth/register', body: {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    await _saveToken(data['token'] as String);
    return _parseUser(data);
  }

  @override
  Future<AppUser> updateName(String userId, String name) async {
    final token = await _requireToken();
    try {
      final data = await _request(
        'PATCH',
        '/auth/me',
        body: {'name': name.trim()},
        token: token,
      );
      return _parseUser(data);
    } on _ApiException catch (e) {
      if (e.status == 401) await _saveToken(null);
      rethrow;
    }
  }

  @override
  Future<void> deleteAccount(String userId) async {
    final token = await _requireToken();
    await _request('DELETE', '/auth/me', token: token);
    await _saveToken(null);
  }

  /// Keluar: cukup membuang token di perangkat (akun tetap ada di server).
  @override
  Future<void> logout() async {
    await _saveToken(null);
  }
}
