import 'package:flutter/foundation.dart';


class ApiConfig {
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl => resolve(
    override: _override,
    release: kReleaseMode,
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
  );

  /// null = konfigurasi aman dipakai; selain itu pesan untuk pengguna/pengembang.
  static String? get configProblem => validate(baseUrl, release: kReleaseMode);

  @visibleForTesting
  static String resolve({
    required String override,
    required bool release,
    required bool isWeb,
    required TargetPlatform platform,
  }) {
    final given = override.trim();
    if (release) return given; // release: tidak ada alamat cadangan
    if (given.isNotEmpty) return given;
    if (!isWeb && platform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api';
    }
    return 'http://localhost:3000/api';
  }

  @visibleForTesting
  static String? validate(String url, {required bool release}) {
    if (!release) return null; // debug boleh HTTP dan alamat lokal
    if (url.isEmpty) {
      return 'Alamat server belum diatur. Bangun aplikasi dengan '
          '--dart-define=API_BASE_URL=https://alamat-server-kamu/api';
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) {
      return 'Alamat server tidak valid.';
    }
    if (uri.scheme != 'https') {
      return 'Aplikasi rilis hanya boleh terhubung ke server lewat HTTPS.';
    }
    const local = {'localhost', '127.0.0.1', '10.0.2.2', '0.0.0.0', '::1'};
    if (local.contains(uri.host)) {
      return 'Aplikasi rilis tidak boleh memakai alamat server lokal (${uri.host}).';
    }
    return null;
  }
}
