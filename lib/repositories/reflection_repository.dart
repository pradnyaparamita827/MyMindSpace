import '../core/constants/reflection_questions.dart';
import '../core/storage/user_json_store.dart';
import '../core/utils/date_utils.dart';
import '../models/reflection.dart';

/// Repository refleksi harian. Disimpan permanen di perangkat per akun
/// beserta tanggal dan waktu pengisian. Belum memakai backend.
class ReflectionRepository {
  final List<Reflection> _items = [];
  final UserJsonStore _store = UserJsonStore('reflections');

  Future<void> switchUser(String? userKey) async {
    _store.setUser(userKey);
    _items.clear();
    final data = await _store.read();
    if (data is List) {
      for (final item in data) {
        try {
          _items.add(_fromJson(Map<String, dynamic>.from(item as Map)));
        } catch (_) {
          // lewati data rusak
        }
      }
    }
  }

  Future<void> _persist() => _store.write(_items.map(_toJson).toList());

  Map<String, dynamic> _toJson(Reflection r) => {
        'id': r.id,
        'questionId': r.questionId,
        'question': r.question,
        'answer': r.answer,
        'dateKey': r.dateKey,
        'createdAt': r.createdAt.toIso8601String(),
        'updatedAt': r.updatedAt.toIso8601String(),
      };

  Reflection _fromJson(Map<String, dynamic> m) => Reflection(
        id: m['id'] as String,
        questionId: m['questionId'] as String,
        question: m['question'] as String,
        answer: m['answer'] as String,
        dateKey: m['dateKey'] as String,
        createdAt: DateTime.parse(m['createdAt'] as String),
        updatedAt: DateTime.parse(m['updatedAt'] as String),
      );

  Future<List<Reflection>> getAll() async {
    final list = List<Reflection>.of(_items)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> save(Reflection r) async {
    _items.removeWhere((x) => x.id == r.id);
    _items.add(r);
    await _persist();
  }

  Future<void> delete(String id) async {
    _items.removeWhere((x) => x.id == id);
    await _persist();
  }

  Future<void> clear() async {
    _items.clear();
    try {
      await _persist();
    } catch (_) {}
  }

  /// Data CONTOH untuk akun demo.
  Future<void> seedDemo() async {
    _items.clear();
    final today = AppDateUtils.startOfDay(DateTime.now());
    const answers = [
      'Menyelesaikan tugas sebelum tenggat.',
      'Sore yang tenang dengan teh dan musik.',
      'Mengatur waktu antara kuliah dan istirahat.',
    ];
    for (var i = 0; i < answers.length; i++) {
      final day = DateTime(today.year, today.month, today.day - (i + 1), 21);
      final q = ReflectionQuestions.forDate(day);
      _items.add(Reflection(
        id: 'reflection_demo_$i',
        questionId: q.id,
        question: q.text,
        answer: answers[i],
        dateKey: AppDateUtils.dateKey(day),
        createdAt: day,
        updatedAt: day,
      ));
    }
    try {
      await _persist();
    } catch (_) {}
  }
}
