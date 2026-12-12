import '../core/network/api_client.dart';
import '../models/mood_entry.dart';
import 'mood_repository.dart';

/// Mood lewat BACKEND (Node.js + PostgreSQL), tabel `mood_entries`.
///
/// Turunan dari [MoodRepository] dengan nama method yang sama, jadi
/// MoodViewModel dan semua layar tidak perlu diubah. Bedanya: data tidak
/// lagi disimpan di SharedPreferences, melainkan di database server.
/// Repository lokal tetap ada (dipakai oleh test yang sudah ada).
///
/// Tidak ada salinan lokal: [getAll] selalu membaca dari server. Jika server
/// tidak bisa dihubungi, ViewModel menampilkan pesan "belum bisa dimuat".
class ApiMoodRepository extends MoodRepository {
  ApiMoodRepository({ApiClient? client}) : _api = client ?? ApiClient();

  final ApiClient _api;

  /// null = belum ada sesi. Data milik akun sebelumnya tidak boleh tampil.
  String? _user;

  ApiException get _noSession =>
      const ApiException(401, 'Sesi berakhir. Silakan masuk lagi.');

  @override
  Future<void> switchUser(String? userKey) async {
    // Data dimuat oleh getAll() (dipanggil MoodViewModel.load), bukan di sini,
    // supaya server yang mati tidak membuat awal sesi macet.
    _user = userKey?.trim().toLowerCase();
  }

  MoodEntry _fromJson(Map<String, dynamic> m) => MoodEntry(
    id: m['id'] as String,
    entryType: m['type'] as String,
    emotions: List<String>.from(m['emotions'] as List),
    intensity: m['intensity'] as int,
    triggers: List<String>.from(m['triggers'] as List),
    note: m['note'] as String?,
    dateKey: m['dateKey'] as String,
    createdAt: ApiClient.parseTime(m['createdAt'])!,
    updatedAt: ApiClient.parseTime(m['updatedAt'])!,
  );

  @override
  Future<List<MoodEntry>> getAll() async {
    if (_user == null) return [];
    final data = await _api.send('GET', '/moods');
    final list = <MoodEntry>[
      for (final item in data['entries'] as List)
        _fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Simpan baru atau perbarui (id sama = update). Melempar [ApiException]
  /// jika gagal, sehingga MoodViewModel menampilkan "Gagal menyimpan".
  @override
  Future<void> save(MoodEntry entry) async {
    if (_user == null) throw _noSession;
    await _api.send(
      'PUT',
      '/moods/${ApiClient.id(entry.id)}',
      body: {
        'type': entry.entryType,
        'emotions': entry.emotions,
        'intensity': entry.intensity,
        'triggers': entry.triggers,
        'note': entry.note,
        'dateKey': entry.dateKey,
        'createdAt': ApiClient.time(entry.createdAt),
        'updatedAt': ApiClient.time(entry.updatedAt),
      },
    );
  }

  @override
  Future<void> delete(String id) async {
    if (_user == null) throw _noSession;
    await _api.send('DELETE', '/moods/${ApiClient.id(id)}');
  }

  /// Tidak ada salinan lokal yang perlu dibersihkan, dan data di server TIDAK dihapus di sini:
  /// akun baru memang kosong, dan hapus akun (DELETE /api/auth/me) sudah menghapus semua
  /// data akun itu di database lewat ON DELETE CASCADE. (Menghapus semua data tanpa menghapus
  /// akun tersedia di backend: DELETE /api/moods.)
  @override
  Future<void> clear() async {}

  /// Data contoh dibuat oleh server (hanya untuk akun demo, hanya jika kosong).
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
