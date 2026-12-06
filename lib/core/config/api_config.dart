import 'package:flutter/foundation.dart';

/// Alamat backend Node.js.
///
/// - Chrome / web / desktop : http://localhost:3000/api
/// - Emulator Android       : http://10.0.2.2:3000/api (10.0.2.2 = komputermu)
/// - HP asli (satu Wi-Fi)   : jalankan dengan alamat IP komputermu, mis.
///     flutter run --dart-define=API_BASE_URL=http://192.168.1.5:3000/api
class ApiConfig {
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api';
    }
    return 'http://localhost:3000/api';
  }
}
