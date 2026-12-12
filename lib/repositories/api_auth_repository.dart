import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/config/api_config.dart';
import '../core/network/session_events.dart';
import '../core/storage/token_store.dart';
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
/// - sesi login = token JWT yang disimpan terenkripsi lewat [TokenStore]
///   (flutter_secure_storage), dan dibatalkan di server saat logout
///
/// [AuthRepository] lokal tetap ada (dipakai oleh test yang sudah ada).
class ApiAuthRepository extends AuthRepository {
  ApiAuthRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _timeout = Duration(seconds: 15);

  // ---------- token ----------
  Future<void> _saveToken(String token) async {
    try {
      await TokenStore.instance.write(token);
    } on TokenStorageException catch (e) {
      throw AuthException(e.message);
    }
  }

  Future<String> _requireToken() async {
    final token = await TokenStore.instance.read();
    if (token == null) {
      throw const AuthException('Sesi berakhir. Silakan masuk lagi.');
    }
    return token;
  }

  /// Token ditolak server (kedaluwarsa / sudah di-logout / akun dihapus):
  /// buang token dan beri tahu aplikasi supaya kembali ke layar login.
  Future<void> _expireSession() async {
    await TokenStore.instance.clear();
    SessionEvents.notifyExpired();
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
    final configProblem = ApiConfig.configProblem;
    if (configProblem != null) throw AuthException(configProblem);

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
    } on FormatException catch (e) {
      debugPrint(
        'ApiAuthRepository: respons ${response.statusCode} bukan JSON: ${e.message}',
      );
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
    final token = await TokenStore.instance.read();
    if (token == null) return null;
    try {
      final data = await _request('GET', '/auth/me', token: token);
      return _parseUser(data);
    } on _ApiException catch (e) {
      if (e.status == 401) {
        await TokenStore.instance
            .clear(); // token kedaluwarsa / sudah di-logout / akun dihapus
        return null;
      }
      rethrow;
    }
    // Jika server mati (error jaringan), token DIBIARKAN supaya sesi bisa
    // pulih saat server menyala lagi; pesan errornya dilempar ke AuthViewModel.
  }

  @override
  Future<AppUser> login(String email, String password) async {
    final data = await _request(
      'POST',
      '/auth/login',
      body: {'email': email.trim().toLowerCase(), 'password': password},
    );
    await _saveToken(data['token'] as String);
    return _parseUser(data);
  }

  @override
  Future<AppUser> register(String name, String email, String password) async {
    final data = await _request(
      'POST',
      '/auth/register',
      body: {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );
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
      if (e.status == 401) await _expireSession();
      rethrow;
    }
  }

  @override
  Future<void> deleteAccount(String userId) async {
    final token = await _requireToken();
    await _request('DELETE', '/auth/me', token: token);
    await TokenStore.instance.clear();
  }

  /// Keluar: token dibatalkan di server (agar tidak bisa dipakai lagi), lalu
  /// dibuang dari perangkat. Jika server tidak terjangkau, token di perangkat
  /// tetap dibuang (pengguna pasti keluar) dan kegagalan di server dicatat.
  @override
  Future<void> logout() async {
    final token = await TokenStore.instance.read();
    if (token != null) {
      try {
        await _request('POST', '/auth/logout', token: token);
      } on AuthException catch (e) {
        debugPrint(
          'ApiAuthRepository: token belum bisa dibatalkan di server: ${e.message}',
        );
      }
    }
    await TokenStore.instance.clear();
  }
}
