import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/core/config/api_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiConfig.resolve', () {
    String resolve({
      String override = '',
      bool release = false,
      bool web = false,
      TargetPlatform p = TargetPlatform.windows,
    }) => ApiConfig.resolve(
      override: override,
      release: release,
      isWeb: web,
      platform: p,
    );

    test('debug: alamat bawaan sesuai platform', () {
      expect(resolve(web: true), 'http://localhost:3000/api');
      expect(resolve(p: TargetPlatform.windows), 'http://localhost:3000/api');
      expect(resolve(p: TargetPlatform.android), 'http://10.0.2.2:3000/api');
    });

    test('debug: API_BASE_URL menggantikan alamat bawaan (mis. IP komputer untuk HP asli)', () {
      expect(
        resolve(
          override: ' http://192.168.1.5:3000/api ',
          p: TargetPlatform.android,
        ),
        'http://192.168.1.5:3000/api',
      );
    });

    test('release: TIDAK ada alamat bawaan (tidak jatuh ke localhost)', () {
      expect(resolve(release: true, p: TargetPlatform.android), '');
      expect(resolve(release: true, web: true), '');
      expect(
        resolve(release: true, override: 'https://api.contoh.com/api'),
        'https://api.contoh.com/api',
      );
    });
  });

  group('ApiConfig.validate', () {
    test('debug boleh HTTP dan alamat lokal', () {
      expect(
        ApiConfig.validate('http://10.0.2.2:3000/api', release: false),
        isNull,
      );
      expect(
        ApiConfig.validate('http://localhost:3000/api', release: false),
        isNull,
      );
    });

    test('release: kosong ditolak dengan petunjuk', () {
      expect(ApiConfig.validate('', release: true), contains('API_BASE_URL'));
    });

    test('release: HTTP biasa ditolak', () {
      expect(
        ApiConfig.validate('http://api.contoh.com/api', release: true),
        contains('HTTPS'),
      );
    });

    test('release: alamat lokal ditolak walau HTTPS', () {
      for (final u in [
        'https://localhost/api',
        'https://127.0.0.1/api',
        'https://10.0.2.2/api',
      ]) {
        expect(
          ApiConfig.validate(u, release: true),
          contains('lokal'),
          reason: u,
        );
      }
    });

    test('release: alamat tidak valid ditolak', () {
      expect(ApiConfig.validate('bukan url', release: true), isNotNull);
    });

    test('release: HTTPS ke server sungguhan diterima', () {
      expect(
        ApiConfig.validate('https://api.contoh.com/api', release: true),
        isNull,
      );
    });
  });
}
