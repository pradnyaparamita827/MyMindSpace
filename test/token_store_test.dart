import 'package:flutter_application_1/core/storage/token_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'token disimpan di penyimpanan aman, dibaca kembali, lalu dihapus',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      final store = SecureTokenStore();
      expect(await store.read(), isNull);
      await store.write('abc');
      expect(await store.read(), 'abc');
      await store.clear();
      expect(await store.read(), isNull);
    },
  );

  test(
    'token lama di SharedPreferences dipindah ke penyimpanan aman lalu dihapus',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({'auth_token_v1': 'token-lama'});
      final store = SecureTokenStore();
      expect(await store.read(), 'token-lama');
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString('auth_token_v1'),
        isNull,
        reason: 'salinan lama harus dihapus',
      );
      expect(
        await store.read(),
        'token-lama',
        reason: 'kini dibaca dari penyimpanan aman',
      );
    },
  );

  test(
    'clear juga menghapus token lama yang tersisa di SharedPreferences',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({'auth_token_v1': 'sisa'});
      final store = SecureTokenStore();
      await store.clear();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('auth_token_v1'), isNull);
    },
  );
}
