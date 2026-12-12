import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../storage/token_store.dart';
import 'session_events.dart';

/// Error dari server (atau jaringan) untuk data pengguna.
/// [status] 0 = tidak bisa terhubung / waktu habis, selain itu kode HTTP (401, 409, ...).
class ApiException implements Exception {
  const ApiException(this.status, this.message);

  final int status;
  final String message;

  bool get isUnauthorized => status == 401;

  @override
  String toString() => message;
}

/// Pesan untuk pengguna: memakai pesan dari server/jaringan bila ada,
/// selain itu pesan cadangan [fallback].
String describeError(Object error, String fallback) {
  if (error is ApiException) return error.message;
  return fallback;
}

/// Klien HTTP untuk data pengguna (mood, jurnal, refleksi, pengingat, aktivitas).
/// Token login dibaca dari [TokenStore] lalu dikirim di setiap request:
/// `Authorization: Bearer <token>`.
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _timeout = Duration(seconds: 15);

  /// Mengirim request dan mengembalikan isi JSON (object) jika sukses (2xx).
  /// Melempar [ApiException] jika gagal; pesan diambil dari server bila ada.
  /// Jika server menjawab 401, token dibuang dan [SessionEvents.expired] dikirim
  /// sehingga aplikasi kembali ke layar login.
  Future<Map<String, dynamic>> send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final configProblem = ApiConfig.configProblem;
    if (configProblem != null) throw ApiException(0, configProblem);

    final token = await TokenStore.instance.read();
    if (token == null) {
      throw const ApiException(401, 'Sesi berakhir. Silakan masuk lagi.');
    }

    final request = http.Request(method, Uri.parse('${ApiConfig.baseUrl}$path'))
      ..headers['Content-Type'] = 'application/json'
      ..headers['Authorization'] = 'Bearer $token';
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      final streamed = await _client.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException(
        0,
        'Server tidak merespons. Coba lagi sebentar.',
      );
    } on http.ClientException {
      throw const ApiException(
        0,
        'Tidak bisa terhubung ke server. Pastikan backend sedang berjalan.',
      );
    }

    var data = <String, dynamic>{};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) data = decoded;
    } on FormatException catch (e) {
      debugPrint(
        'ApiClient: respons ${response.statusCode} bukan JSON: ${e.message}',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    final message = data['message'] is String
        ? data['message'] as String
        : 'Terjadi kendala di server (${response.statusCode}).';

    if (response.statusCode == 401) {
      // Hanya jika token yang ditolak masih token yang sedang dipakai. Jawaban 401
      // yang terlambat tiba dari akun sebelumnya tidak boleh mengeluarkan akun
      // yang baru saja login.
      if (await TokenStore.instance.read() == token) {
        await TokenStore.instance.clear();
        SessionEvents.notifyExpired();
      }
    }
    throw ApiException(response.statusCode, message);
  }

  /// Waktu dikirim dalam UTC (berakhiran Z) supaya tidak bergeser oleh zona waktu.
  static String time(DateTime d) => d.toUtc().toIso8601String();

  /// Waktu dari server (UTC) diubah ke zona waktu HP agar tampil benar di layar.
  static DateTime? parseTime(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toLocal();

  /// Selisih zona waktu HP dari UTC dalam menit (WIB = 420). Dipakai untuk
  /// membuat data contoh dengan "hari ini" yang benar.
  static int get tzOffsetMinutes => DateTime.now().timeZoneOffset.inMinutes;

  /// Aman dipakai sebagai bagian URL.
  static String id(String value) => Uri.encodeComponent(value);
}
