import '../core/network/api_client.dart';
import '../models/reminder.dart';
import 'reminder_repository.dart';

/// Pengaturan pengingat lewat BACKEND (Node.js + PostgreSQL), tabel `reminders`.
/// Turunan dari [ReminderRepository]; method-nya sama.
///
/// Khusus pengingat, salinan lokal tetap dipakai sebagai cadangan. Alasannya:
/// jika server sedang mati saat aplikasi dibuka, pengaturan yang terbaca akan
/// "mati" dan ReminderViewModel akan MEMBATALKAN notifikasi yang sudah terjadwal.
/// Dengan salinan lokal, notifikasi tetap sesuai pengaturan terakhir.
class ApiReminderRepository extends ReminderRepository {
  ApiReminderRepository({ApiClient? client}) : _api = client ?? ApiClient();

  final ApiClient _api;
  String? _user;
  Reminder _current = const Reminder();

  @override
  Future<void> switchUser(String? userKey) async {
    await super.switchUser(userKey); // memuat salinan lokal akun ini
    _current = await super.get();
    _user = userKey?.trim().toLowerCase();
    if (_user == null) return;
    try {
      final data = await _api.send('GET', '/reminder');
      final m = data['reminder'] as Map<String, dynamic>;
      final remote = Reminder(
        isEnabled: m['isEnabled'] as bool,
        hour: m['hour'] as int,
        minute: m['minute'] as int,
      );
      _current = remote;
      try {
        await super.save(remote); // perbarui salinan lokal
      } catch (_) {}
    } catch (_) {
      // Server tidak terjangkau: pakai salinan lokal.
    }
  }

  @override
  Future<Reminder> get() async => _current;

  /// Menyimpan ke server. Melempar [ApiException] jika gagal, sehingga
  /// ReminderViewModel menampilkan "Pengaturan gagal disimpan".
  @override
  Future<void> save(Reminder r) async {
    if (_user == null) {
      throw const ApiException(401, 'Sesi berakhir. Silakan masuk lagi.');
    }
    await _api.send('PUT', '/reminder', body: {
      'isEnabled': r.isEnabled,
      'hour': r.hour,
      'minute': r.minute,
    });
    _current = r;
    try {
      await super.save(r);
    } catch (_) {}
  }

  @override
  Future<void> clear() async {
    _current = const Reminder();
    try {
      await super.save(const Reminder()); // bersihkan salinan lokal
    } catch (_) {}
    if (_user == null) return;
    try {
      await _api.send('PUT', '/reminder', body: {
        'isEnabled': false,
        'hour': 20,
        'minute': 0,
      });
    } catch (_) {}
  }
}
