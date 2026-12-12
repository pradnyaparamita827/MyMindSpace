import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../models/activity.dart';
import 'activity_repository.dart';

/// Riwayat aktivitas & aktivitas tersimpan lewat BACKEND (Node.js + PostgreSQL),
/// tabel `activity_logs` dan `saved_activities`.
/// Turunan dari [ActivityRepository]; method-nya sama.
///
/// ActivityViewModel.load() tidak menangkap error, jadi repository ini tidak
/// pernah melempar saat membaca: ia menyimpan salinan di memori yang
/// disinkronkan dari server, dan mencoba lagi di pembacaan berikutnya jika
/// sinkronisasi terakhir gagal.
class ApiActivityRepository extends ActivityRepository {
  ApiActivityRepository({ApiClient? client}) : _api = client ?? ApiClient();

  final ApiClient _api;
  String? _user;
  List<ActivityLog> _logs = [];
  Set<String> _saved = {};
  bool _synced = false;

  ApiException get _noSession =>
      const ApiException(401, 'Sesi berakhir. Silakan masuk lagi.');

  ActivityLog _logFromJson(Map<String, dynamic> m) => ActivityLog(
    id: m['id'] as String,
    activityId: m['activityId'] as String,
    moodEntryId: m['moodEntryId'] as String?,
    status: ActivityStatus.values.firstWhere(
      (s) => s.name == m['status'],
      orElse: () => ActivityStatus.notTried,
    ),
    startedAt: ApiClient.parseTime(m['startedAt']),
    completedAt: ApiClient.parseTime(m['completedAt']),
    afterFeeling: m['afterFeeling'] as String?,
    afterNote: m['afterNote'] as String?,
    createdAt: ApiClient.parseTime(m['createdAt'])!,
    updatedAt: ApiClient.parseTime(m['updatedAt'])!,
  );

  /// Mengambil riwayat dari server. Melempar [ApiException] jika gagal.
  Future<void> _sync() async {
    final data = await _api.send('GET', '/activities');
    _logs = <ActivityLog>[
      for (final item in data['logs'] as List)
        _logFromJson(Map<String, dynamic>.from(item as Map)),
    ];
    final saved = data['saved'];
    _saved = saved is List ? saved.whereType<String>().toSet() : <String>{};
    _synced = true;
  }

  @override
  Future<void> switchUser(String? userKey) async {
    _user = userKey?.trim().toLowerCase();
    _logs = [];
    _saved = {};
    _synced = false;
    if (_user == null) return;
    try {
      await _sync();
    } catch (e) {
      // Tidak boleh macet di awal sesi. Pembacaan berikutnya (getLogs/getSaved)
      // mencoba lagi dan melempar error ke ActivityViewModel.load.
      debugPrint('ApiActivityRepository: riwayat belum bisa dimuat: $e');
    }
  }

  @override
  Future<List<ActivityLog>> getLogs() async {
    if (_user != null && !_synced) await _sync();
    final list = List<ActivityLog>.of(_logs);
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  @override
  Future<Set<String>> getSaved() async {
    if (_user != null && !_synced) await _sync();
    return Set<String>.of(_saved);
  }

  @override
  Future<void> saveLog(ActivityLog log) async {
    if (_user == null) throw _noSession;
    await _api.send(
      'PUT',
      '/activities/logs/${ApiClient.id(log.id)}',
      body: {
        'activityId': log.activityId,
        'moodEntryId': log.moodEntryId,
        'status': log.status.name,
        'startedAt': log.startedAt == null
            ? null
            : ApiClient.time(log.startedAt!),
        'completedAt': log.completedAt == null
            ? null
            : ApiClient.time(log.completedAt!),
        'afterFeeling': log.afterFeeling,
        'afterNote': log.afterNote,
        'createdAt': ApiClient.time(log.createdAt),
        'updatedAt': ApiClient.time(log.updatedAt),
      },
    );
    _logs = [
      for (final l in _logs)
        if (l.id != log.id) l,
      log,
    ];
  }

  @override
  Future<void> setSaved(String activityId, bool saved) async {
    if (_user == null) throw _noSession;
    await _api.send(
      saved ? 'PUT' : 'DELETE',
      '/activities/saved/${ApiClient.id(activityId)}',
    );
    if (saved) {
      _saved.add(activityId);
    } else {
      _saved.remove(activityId);
    }
  }

  /// Membersihkan salinan di memori. Data di server tidak dihapus di sini
  /// (hapus akun sudah menghapusnya lewat ON DELETE CASCADE; menghapus semua
  /// riwayat saja: DELETE /api/activities).
  @override
  Future<void> clear() async {
    _logs = [];
    _saved = {};
  }
}
