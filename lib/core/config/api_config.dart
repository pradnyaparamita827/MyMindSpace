import 'package:flutter/foundation.dart';

/// Alamat backend Node.js.
///
/// DEBUG (flutter run) - alamat bawaan untuk backend lokal:
/// - Chrome / web / desktop : http://localhost:3000/api
/// - Emulator Android       : http://10.0.2.2:3000/api (10.0.2.2 = komputermu)
/// - HP asli (satu Wi-Fi)   : jalankan dengan alamat IP komputermu, mis.
///     flutter run --dart-define=API_BASE_URL=http://192.168.1.5:3000/api
///
/// RELEASE (flutter build apk --release) - TIDAK ADA alamat bawaan. Alamat wajib
/// diberikan dan wajib HTTPS, bukan localhost:
///     flutter build apk --release --dart-define=API_BASE_URL=https://api.contoh.com/api
/// Jika tidak, aplikasi menampilkan pesan yang jelas dan tidak mengirim apa pun.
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
