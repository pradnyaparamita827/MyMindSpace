import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../core/utils/date_utils.dart';
import '../models/journal.dart';
import '../repositories/journal_repository.dart';

class JournalViewModel extends ChangeNotifier {
  JournalViewModel(this._repo) {
    load();
  }
  final JournalRepository _repo;

  List<Journal> _items = [];
  bool _loading = true;
  String? _error;

  /// Penghitung agar ID jurnal selalu unik.
  static int _idSeq = 0;

  String _query = '';
  DateTime? _filterDate;

  List<Journal> get items => List.unmodifiable(_items);

  String get query => _query;
  DateTime? get filterDate => _filterDate;
  bool get hasFilter => _query.trim().isNotEmpty || _filterDate != null;

  /// Jurnal setelah pencarian (judul/isi) dan filter tanggal diterapkan.
  List<Journal> get filtered {
    final q = _query.trim().toLowerCase();
    return _items.where((j) {
      if (_filterDate != null &&
          !AppDateUtils.isSameDay(j.createdAt, _filterDate!)) {
        return false;
      }
      if (q.isEmpty) return true;
      return j.title.toLowerCase().contains(q) ||
          j.content.toLowerCase().contains(q);
    }).toList();
  }

  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    notifyListeners();
  }

  void setFilterDate(DateTime? date) {
    _filterDate = date;
    notifyListeners();
  }

  void clearFilters() {
    _query = '';
    _filterDate = null;
    notifyListeners();
  }

  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    try {
      _items = await _repo.getAll();
      _error = null;
    } catch (e) {
      _error = describeError(e, 'Jurnal belum bisa dimuat. Coba lagi.');
    }
    _loading = false;
    notifyListeners();
  }

  List<Journal> forMood(String moodEntryId) =>
      _items.where((j) => j.moodEntryId == moodEntryId).toList();

  String? _validate(String title, String content) {
    final t = title.trim();
    if (t.isEmpty) return 'Judul wajib diisi.';
    if (t.length > 100) return 'Judul maksimal 100 karakter.';
    if (content.trim().isEmpty) return 'Tulis sesuatu di jurnalmu dulu ya.';
    if (content.length > 10000) {
      return 'Jurnal terlalu panjang (maksimal 10.000 karakter).';
    }
    return null;
  }

  Future<String?> add({
    required String title,
    required String content,
    String? moodEntryId,
    String? activityLogId,
  }) async {
    final error = _validate(title, content);
    if (error != null) return error;
    final now = DateTime.now();
    try {
      await _repo.save(
        Journal(
          id: 'journal_${now.microsecondsSinceEpoch}_${_idSeq++}',
          title: title.trim(),
          content: content.trim(),
          moodEntryId: moodEntryId,
          activityLogId: activityLogId,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await load();
      return null;
    } catch (e) {
      return describeError(e, 'Gagal menyimpan. Silakan coba lagi.');
    }
  }

  Future<String?> update(
    Journal old, {
    required String title,
    required String content,
  }) async {
    final error = _validate(title, content);
    if (error != null) return error;
    try {
      await _repo.save(
        Journal(
          id: old.id,
          title: title.trim(),
          content: content.trim(),
          moodEntryId: old.moodEntryId,
          activityLogId: old.activityLogId,
          createdAt: old.createdAt,
          updatedAt: DateTime.now(),
        ),
      );
      await load();
      return null;
    } catch (e) {
      return describeError(e, 'Gagal menyimpan. Silakan coba lagi.');
    }
  }

  /// Mengembalikan pesan jika gagal, atau null jika berhasil.
  Future<String?> delete(String id) async {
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

  /// Ganti akun aktif (memuat jurnal milik akun itu). null = keluar sesi.
  Future<void> switchUser(String? userKey) async {
    await _repo.switchUser(userKey);
    await load();
  }

  Future<void> seedDemo() async {
    await _repo.seedDemo();
    await load();
  }
}
