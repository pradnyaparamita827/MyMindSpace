import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../models/activity.dart';
import '../repositories/activity_repository.dart';

/// Status dan riwayat aktivitas pengguna (per akun, persisten).
class ActivityViewModel extends ChangeNotifier {
  ActivityViewModel(this._repo);
  final ActivityRepository _repo;

  /// Penghitung agar ID catatan aktivitas selalu unik.
  static int _idSeq = 0;

  List<ActivityLog> _logs = [];
  Set<String> _saved = {};

  String? _error;

  List<ActivityLog> get logs => List.unmodifiable(_logs);

  /// Pesan jika riwayat aktivitas gagal dimuat dari server (null = baik-baik saja).
  String? get error => _error;

  Future<void> load() async {
    try {
      _logs = await _repo.getLogs();
      _saved = await _repo.getSaved();
      _error = null;
    } catch (e) {
      debugPrint('ActivityViewModel.load gagal: $e');
      _error = describeError(
        e,
        'Riwayat aktivitas belum bisa dimuat. Coba lagi.',
      );
    }
    notifyListeners();
  }

  Future<void> switchUser(String? userKey) async {
    await _repo.switchUser(userKey);
    await load();
  }

  Future<void> clearAll() async {
    await _repo.clear();
    await load();
  }

  // ---------- pencarian data ----------

  /// Catatan terbaru untuk aktivitas pada konteks check-in tertentu.
  ActivityLog? logFor(String activityId, String? moodEntryId) {
    ActivityLog? best;
    for (final l in _logs) {
      if (l.activityId != activityId || l.moodEntryId != moodEntryId) continue;
      if (best == null || l.updatedAt.isAfter(best.updatedAt)) best = l;
    }
    return best;
  }

  ActivityLog? logById(String id) {
    for (final l in _logs) {
      if (l.id == id) return l;
    }
    return null;
  }

  ActivityStatus statusOf(String activityId, String? moodEntryId) =>
      logFor(activityId, moodEntryId)?.status ?? ActivityStatus.notTried;

  bool isSaved(String activityId) => _saved.contains(activityId);
  List<String> get savedIds => _saved.toList();

  // ---------- aksi ----------

  /// Memulai aktivitas. Jika sudah berjalan, tidak membuat catatan ganda.
  /// Mengembalikan pesan jika gagal, atau null jika berhasil.
  Future<String?> start(String activityId, String? moodEntryId) async {
    final existing = logFor(activityId, moodEntryId);
    if (existing != null && existing.status == ActivityStatus.inProgress) {
      return null;
    }
    final now = DateTime.now();
    try {
      await _repo.saveLog(
        ActivityLog(
          id: 'act_${now.microsecondsSinceEpoch}_${_idSeq++}',
          activityId: activityId,
          moodEntryId: moodEntryId,
          status: ActivityStatus.inProgress,
          startedAt: now,
          createdAt: now,
          updatedAt: now,
        ),
      );
    } catch (e) {
      return describeError(e, 'Aktivitas gagal disimpan. Silakan coba lagi.');
    }
    await load();
    return null;
  }

  /// Menandai selesai (jika belum dimulai, langsung dibuat sebagai selesai).
  /// Tidak pernah menyimpulkan mood membaik; perasaan sesudahnya hanya diisi pengguna.
  Future<String?> complete(String activityId, String? moodEntryId) async {
    final now = DateTime.now();
    final existing = logFor(activityId, moodEntryId);
    try {
      if (existing != null && existing.status == ActivityStatus.inProgress) {
        await _repo.saveLog(
          existing.copyWith(
            status: ActivityStatus.done,
            completedAt: now,
            updatedAt: now,
          ),
        );
      } else {
        await _repo.saveLog(
          ActivityLog(
            id: 'act_${now.microsecondsSinceEpoch}_${_idSeq++}',
            activityId: activityId,
            moodEntryId: moodEntryId,
            status: ActivityStatus.done,
            completedAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    } catch (e) {
      return describeError(e, 'Aktivitas gagal disimpan. Silakan coba lagi.');
    }
    await load();
    return null;
  }

  /// Menyimpan perasaan setelah aktivitas (opsional, diisi pengguna).
  Future<String?> saveAfterFeeling(
    String logId, {
    String? feeling,
    String? note,
  }) async {
    final log = logById(logId);
    if (log == null) return 'Catatan aktivitas tidak ditemukan.';
    final cleanNote = note?.trim();
    try {
      await _repo.saveLog(
        log.copyWith(
          afterFeeling: feeling,
          afterNote: (cleanNote == null || cleanNote.isEmpty)
              ? null
              : cleanNote,
        ),
      );
    } catch (e) {
      return describeError(e, 'Gagal menyimpan. Silakan coba lagi.');
    }
    await load();
    return null;
  }

  Future<String?> toggleSaved(String activityId) async {
    try {
      await _repo.setSaved(activityId, !_saved.contains(activityId));
    } catch (e) {
      return describeError(e, 'Gagal menyimpan. Silakan coba lagi.');
    }
    await load();
    return null;
  }

  // ---------- statistik deskriptif (untuk Insight) ----------

  List<ActivityLog> completedSince(DateTime from) => _logs
      .where(
        (l) =>
            l.status == ActivityStatus.done &&
            l.completedAt != null &&
            !l.completedAt!.isBefore(from),
      )
      .toList();

  /// ID aktivitas yang paling sering diselesaikan (null jika belum ada).
  String? mostFrequentSince(DateTime from) {
    final counts = <String, int>{};
    for (final l in completedSince(from)) {
      counts[l.activityId] = (counts[l.activityId] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    final sorted = counts.entries.toList()
      ..sort((a, b) {
        final c = b.value.compareTo(a.value);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    return sorted.first.key;
  }

  int countOf(String activityId, DateTime from) =>
      completedSince(from).where((l) => l.activityId == activityId).length;
}
