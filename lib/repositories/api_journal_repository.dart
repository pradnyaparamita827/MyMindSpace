import '../core/network/api_client.dart';
import '../models/journal.dart';
import 'journal_repository.dart';

/// Jurnal lewat BACKEND (Node.js + PostgreSQL), tabel `journals`.
/// Turunan dari [JournalRepository]; method-nya sama, jadi JournalViewModel
/// dan layar tidak perlu diubah.
class ApiJournalRepository extends JournalRepository {
  ApiJournalRepository({ApiClient? client}) : _api = client ?? ApiClient();

  final ApiClient _api;
  String? _user;

  ApiException get _noSession =>
      const ApiException(401, 'Sesi berakhir. Silakan masuk lagi.');

  @override
  Future<void> switchUser(String? userKey) async {
    _user = userKey?.trim().toLowerCase();
  }

  Journal _fromJson(Map<String, dynamic> m) => Journal(
    id: m['id'] as String,
    title: m['title'] as String,
    content: m['content'] as String,
    moodEntryId: m['moodEntryId'] as String?,
    activityLogId: m['activityLogId'] as String?,
    createdAt: ApiClient.parseTime(m['createdAt'])!,
    updatedAt: ApiClient.parseTime(m['updatedAt'])!,
  );

  @override
  Future<List<Journal>> getAll() async {
    if (_user == null) return [];
    final data = await _api.send('GET', '/journals');
    final list = <Journal>[
      for (final item in data['journals'] as List)
        _fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> save(Journal j) async {
    if (_user == null) throw _noSession;
    await _api.send(
      'PUT',
      '/journals/${ApiClient.id(j.id)}',
      body: {
        'title': j.title,
        'content': j.content,
        'moodEntryId': j.moodEntryId,
        'activityLogId': j.activityLogId,
        'createdAt': ApiClient.time(j.createdAt),
        'updatedAt': ApiClient.time(j.updatedAt),
      },
    );
  }

  @override
  Future<void> delete(String id) async {
    if (_user == null) throw _noSession;
    await _api.send('DELETE', '/journals/${ApiClient.id(id)}');
  }

  /// Tidak ada salinan lokal yang perlu dibersihkan, dan data di server TIDAK dihapus di sini:
  /// akun baru memang kosong, dan hapus akun (DELETE /api/auth/me) sudah menghapus semua
  /// data akun itu di database lewat ON DELETE CASCADE. (Menghapus semua data tanpa menghapus
  /// akun tersedia di backend: DELETE /api/journals.)
  @override
  Future<void> clear() async {}

  /// Data contoh dibuat oleh server (satu panggilan mengisi mood, jurnal, refleksi).
  @override
  Future<void> seedDemo() async {
    if (_user == null) return;
    // Gagal = melempar ApiException; pemanggil (SessionHelper) yang mencatat/menanganinya.
    await _api.send(
      'POST',
      '/demo/seed',
      body: {'tzOffsetMinutes': ApiClient.tzOffsetMinutes},
    );
  }
}
