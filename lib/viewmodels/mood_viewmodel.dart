import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../core/utils/date_utils.dart';
import '../models/mood_entry.dart';
import '../repositories/mood_repository.dart';

/// Statistik satu periode: jumlah sesi check-in dan rata-rata intensitas.
class PeriodStats {
  const PeriodStats({required this.count, required this.average});

  /// Jumlah sesi check-in valid (satu sesi = satu check-in, berapa pun
  /// jumlah perasaan yang dipilih).
  final int count;

  /// Total intensitas / jumlah sesi. null jika belum ada data.
  final double? average;
}

class MoodViewModel extends ChangeNotifier {
  MoodViewModel(this._repo) {
    load();
  }
  final MoodRepository _repo;

  List<MoodEntry> _entries = [];
  bool _loading = true;
  String? _error;

  List<MoodEntry> get entries => List.unmodifiable(_entries);
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    try {
      _entries = await _repo.getAll();
      _error = null;
    } catch (e) {
      _error = describeError(e, 'Check-in belum bisa dimuat. Coba lagi.');
    }
    _loading = false;
    notifyListeners();
  }

  MoodEntry? _find(String id) {
    for (final e in _entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  MoodEntry? byId(String id) => _find(id);

  /// Daily check-in hari ini (maksimal satu per hari).
  MoodEntry? get todayDaily => _find(AppDateUtils.dailyEntryId(DateTime.now()));

  MoodEntry? get latest => _entries.isEmpty ? null : _entries.first;

  List<MoodEntry> entriesOn(DateTime day) {
    final key = AppDateUtils.dateKey(day);
    return _entries.where((e) => e.dateKey == key).toList();
  }

  List<MoodEntry> entriesInRange(DateTime start, DateTime endExclusive) =>
      _entries
          .where(
            (e) =>
                !e.createdAt.isBefore(start) &&
                e.createdAt.isBefore(endExclusive),
          )
          .toList();

  /// Entri dari [firstDay] sampai [lastDay] (keduanya termasuk), berdasarkan
  /// dateKey. Dipakai Home dan History agar kalender dan daftar konsisten.
  List<MoodEntry> entriesBetweenDays(DateTime firstDay, DateTime lastDay) {
    final a = AppDateUtils.dateKey(firstDay);
    final b = AppDateUtils.dateKey(lastDay);
    return _entries
        .where(
          (e) => e.dateKey.compareTo(a) >= 0 && e.dateKey.compareTo(b) <= 0,
        )
        .toList();
  }

  /// Data valid: intensitas 1-5 dan minimal satu perasaan.
  static bool isValidEntry(MoodEntry e) =>
      e.intensity >= 1 && e.intensity <= 5 && e.emotions.isNotEmpty;

  static double? average(List<MoodEntry> list) {
    final valid = list.where(isValidEntry).toList();
    if (valid.isEmpty) return null;
    return valid.fold<int>(0, (s, e) => s + e.intensity) / valid.length;
  }

  /// Statistik dari [firstDay] sampai [lastDay] (keduanya termasuk),
  /// dihitung dari data aktual yang tersimpan. Data tidak valid diabaikan.
  PeriodStats statsBetween(DateTime firstDay, DateTime lastDay) {
    final valid = entriesBetweenDays(
      firstDay,
      lastDay,
    ).where(isValidEntry).toList();
    return PeriodStats(count: valid.length, average: average(valid));
  }

  /// Mengembalikan pesan error (String) jika gagal, atau null jika berhasil.
  Future<String?> saveEntry({
    String? editingId,
    required String entryType,
    required List<String> emotions,
    required int intensity,
    required List<String> triggers,
    String? note,
  }) async {
    if (emotions.isEmpty) return 'Pilih minimal satu perasaan.';
    if (triggers.isEmpty) return 'Pilih minimal satu hal yang terkait.';
    if (intensity < 1 || intensity > 5) {
      return 'Intensitas harus antara 1 dan 5.';
    }
    final cleanNote = note?.trim();
    if (cleanNote != null && cleanNote.length > 500) {
      return 'Catatan terlalu panjang (maksimal 500 karakter).';
    }

    final now = DateTime.now();
    MoodEntry? existing;
    if (editingId != null) {
      existing = _find(editingId);
    } else if (entryType == 'daily') {
      existing = todayDaily; // satu daily per hari -> perbarui
    }

    final id =
        existing?.id ??
        (entryType == 'daily'
            ? AppDateUtils.dailyEntryId(now)
            : 'quick_${now.microsecondsSinceEpoch}_${_idSeq++}');

    final entry = MoodEntry(
      id: id,
      entryType: existing?.entryType ?? entryType,
      emotions: List<String>.of(emotions),
      intensity: intensity,
      triggers: List<String>.of(triggers),
      note: (cleanNote == null || cleanNote.isEmpty) ? null : cleanNote,
      dateKey: existing?.dateKey ?? AppDateUtils.dateKey(now),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      await _repo.save(entry);
      _lastSaved = entry;
      await load();
      return null;
    } catch (e) {
      return describeError(e, 'Gagal menyimpan. Silakan coba lagi.');
    }
  }

  /// Penghitung agar ID check-in selalu unik, walau jam sistem (mis. di Windows)
  /// punya resolusi kasar dan dua simpanan terjadi pada waktu yang sama.
  static int _idSeq = 0;

  /// Check-in yang baru saja berhasil disimpan (dipakai untuk halaman feedback).
  MoodEntry? get lastSaved => _lastSaved;
  MoodEntry? _lastSaved;

  /// Mengembalikan pesan jika gagal, atau null jika berhasil.
  Future<String?> deleteEntry(String id) async {
    try {
      await _repo.delete(id);
    } catch (e) {
      return describeError(e, 'Gagal menghapus. Silakan coba lagi.');
    }
    await load();
    return null;
  }

  Future<void> clearAll() async {
    await _repo.clear();
    await load();
  }

  Future<void> seedDemo() async {
    await _repo.seedDemo();
    await load();
  }

  /// Ganti akun aktif (memuat data lokal milik akun itu). null = keluar sesi.
  Future<void> switchUser(String? userKey) async {
    await _repo.switchUser(userKey);
    await load();
  }
}
