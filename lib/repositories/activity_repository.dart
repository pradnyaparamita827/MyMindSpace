import '../core/storage/user_json_store.dart';
import '../models/activity.dart';

/// Riwayat aktivitas dan aktivitas tersimpan. Disimpan permanen di perangkat
/// per akun (belum memakai backend).
class ActivityRepository {
  final List<ActivityLog> _logs = [];
  final Set<String> _saved = {};
  final UserJsonStore _store = UserJsonStore('activities');

  Future<void> switchUser(String? userKey) async {
    _store.setUser(userKey);
    _logs.clear();
    _saved.clear();
    final data = await _store.read();
    if (data is Map) {
      final logs = data['logs'];
      if (logs is List) {
        for (final item in logs) {
          try {
            _logs.add(
              ActivityLog.fromJson(Map<String, dynamic>.from(item as Map)),
            );
          } catch (_) {
            // lewati data rusak
          }
        }
      }
      final saved = data['saved'];
      if (saved is List) _saved.addAll(saved.whereType<String>());
    }
  }

  Future<void> _persist() => _store.write({
    'logs': _logs.map((l) => l.toJson()).toList(),
    'saved': _saved.toList(),
  });

  Future<List<ActivityLog>> getLogs() async {
    final list = List<ActivityLog>.of(_logs)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Future<Set<String>> getSaved() async => Set<String>.of(_saved);

  Future<void> saveLog(ActivityLog log) async {
    _logs.removeWhere((l) => l.id == log.id);
    _logs.add(log);
    await _persist();
  }

  Future<void> setSaved(String activityId, bool saved) async {
    if (saved) {
      _saved.add(activityId);
    } else {
      _saved.remove(activityId);
    }
    await _persist();
  }

  Future<void> clear() async {
    _logs.clear();
    _saved.clear();
    try {
      await _persist();
    } catch (_) {}
  }
}
