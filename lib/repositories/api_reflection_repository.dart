import '../core/network/api_client.dart';
import '../models/reflection.dart';
import 'reflection_repository.dart';

/// Refleksi harian lewat BACKEND (Node.js + PostgreSQL), tabel `reflections`.
/// Turunan dari [ReflectionRepository]; method-nya sama.
class ApiReflectionRepository extends ReflectionRepository {
  ApiReflectionRepository({ApiClient? client}) : _api = client ?? ApiClient();

  final ApiClient _api;
  String? _user;

  ApiException get _noSession =>
      const ApiException(401, 'Sesi berakhir. Silakan masuk lagi.');

  @override
  Future<void> switchUser(String? userKey) async {
    _user = userKey?.trim().toLowerCase();
  }

  Reflection _fromJson(Map<String, dynamic> m) => Reflection(
    id: m['id'] as String,
    questionId: m['questionId'] as String,
    question: m['question'] as String,
    answer: m['answer'] as String,
    dateKey: m['dateKey'] as String,
    createdAt: ApiClient.parseTime(m['createdAt'])!,
    updatedAt: ApiClient.parseTime(m['updatedAt'])!,
  );

  @override
  Future<List<Reflection>> getAll() async {
    if (_user == null) return [];
    final data = await _api.send('GET', '/reflections');
    final list = <Reflection>[
      for (final item in data['reflections'] as List)
        _fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> save(Reflection r) async {
    if (_user == null) throw _noSession;
    await _api.send(
      'PUT',
      '/reflections/${ApiClient.id(r.id)}',
      body: {
        'questionId': r.questionId,
        'question': r.question,
        'answer': r.answer,
        'dateKey': r.dateKey,
        'createdAt': ApiClient.time(r.createdAt),
        'updatedAt': ApiClient.time(r.updatedAt),
      },
    );
  }

  @override
  Future<void> delete(String id) async {
    if (_user == null) throw _noSession;
    await _api.send('DELETE', '/reflections/${ApiClient.id(id)}');
  }

  /// Tidak ada salinan lokal yang perlu dibersihkan, dan data di server TIDAK dihapus di sini:
  /// akun baru memang kosong, dan hapus akun (DELETE /api/auth/me) sudah menghapus semua
  /// data akun itu di database lewat ON DELETE CASCADE. (Menghapus semua data tanpa menghapus
  /// akun tersedia di backend: DELETE /api/reflections.)
  @override
  Future<void> clear() async {}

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
