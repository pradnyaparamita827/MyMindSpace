import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../core/constants/reflection_questions.dart';
import '../core/utils/date_utils.dart';
import '../models/reflection.dart';
import '../repositories/reflection_repository.dart';

class ReflectionViewModel extends ChangeNotifier {
  /// Penghitung agar ID refleksi selalu unik.
  static int _idSeq = 0;

  ReflectionViewModel(this._repo) {
    load();
  }
  final ReflectionRepository _repo;

  List<Reflection> _items = [];
  bool _loading = true;
  String? _error;

  List<Reflection> get items => List.unmodifiable(_items);
  bool get loading => _loading;
  String? get error => _error;

  ReflectionQuestion get todayQuestion =>
      ReflectionQuestions.forDate(DateTime.now());

  Reflection? get todayReflection {
    final key = AppDateUtils.dateKey(DateTime.now());
    final qid = todayQuestion.id;
    for (final r in _items) {
      if (r.dateKey == key && r.questionId == qid) return r;
    }
    return null;
  }

  Future<void> load() async {
    try {
      _items = await _repo.getAll();
      _error = null;
    } catch (e) {
      _error = describeError(e, 'Refleksi belum bisa dimuat. Coba lagi.');
    }
    _loading = false;
    notifyListeners();
  }

  String? _validate(String answer) {
    if (answer.trim().isEmpty) return 'Tulis jawabanmu dulu ya.';
    if (answer.length > 2000) {
      return 'Jawaban terlalu panjang (maksimal 2.000 karakter).';
    }
    return null;
  }

  /// Simpan jawaban hari ini (buat baru atau perbarui yang sudah ada).
  Future<String?> saveToday(String answer) async {
    final error = _validate(answer);
    if (error != null) return error;
    final now = DateTime.now();
    final existing = todayReflection;
    final q = todayQuestion;
    try {
      await _repo.save(
        Reflection(
          id:
              existing?.id ??
              'reflection_${now.microsecondsSinceEpoch}_${_idSeq++}',
          questionId: q.id,
          question: q.text,
          answer: answer.trim(),
          dateKey: existing?.dateKey ?? AppDateUtils.dateKey(now),
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        ),
      );
      await load();
      return null;
    } catch (e) {
      return describeError(e, 'Gagal menyimpan. Silakan coba lagi.');
    }
  }

  Future<String?> updateAnswer(Reflection old, String answer) async {
    final error = _validate(answer);
    if (error != null) return error;
    try {
      await _repo.save(
        Reflection(
          id: old.id,
          questionId: old.questionId,
          question: old.question,
          answer: answer.trim(),
          dateKey: old.dateKey,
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

  /// Ganti akun aktif (memuat refleksi milik akun itu). null = keluar sesi.
  Future<void> switchUser(String? userKey) async {
    await _repo.switchUser(userKey);
    await load();
  }

  Future<void> seedDemo() async {
    await _repo.seedDemo();
    await load();
  }
}
