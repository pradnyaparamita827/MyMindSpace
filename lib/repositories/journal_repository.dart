import '../core/storage/user_json_store.dart';
import '../core/utils/date_utils.dart';
import '../models/journal.dart';

/// Repository jurnal. Disimpan permanen di perangkat per akun
/// (urutan terbaru lebih dulu). Belum memakai backend.
class JournalRepository {
  final List<Journal> _items = [];
  final UserJsonStore _store = UserJsonStore('journals');

  /// Ganti akun aktif dan muat jurnal milik akun itu.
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

  Map<String, dynamic> _toJson(Journal j) => {
        'id': j.id,
        'title': j.title,
        'content': j.content,
        'moodEntryId': j.moodEntryId,
        'activityLogId': j.activityLogId,
        'createdAt': j.createdAt.toIso8601String(),
        'updatedAt': j.updatedAt.toIso8601String(),
      };

  Journal _fromJson(Map<String, dynamic> m) => Journal(
        id: m['id'] as String,
        title: m['title'] as String,
        content: m['content'] as String,
        moodEntryId: m['moodEntryId'] as String?,
        activityLogId: m['activityLogId'] as String?,
        createdAt: DateTime.parse(m['createdAt'] as String),
        updatedAt: DateTime.parse(m['updatedAt'] as String),
      );

  Future<List<Journal>> getAll() async {
    final list = List<Journal>.of(_items)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> save(Journal j) async {
    _items.removeWhere((x) => x.id == j.id);
    _items.add(j);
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
    DateTime at(int daysAgo, int hour) =>
        DateTime(today.year, today.month, today.day - daysAgo, hour, 15);

    final yesterday = at(1, 21);
    _items.addAll([
      Journal(
        id: 'journal_demo_1',
        title: 'Hari yang panjang',
        content:
            'Hari ini terasa lebih berat dari biasanya. Ada tiga tenggat dan '
            'hampir tidak sempat istirahat. Menulis ini membantuku sedikit melambat.',
        moodEntryId: AppDateUtils.dailyEntryId(yesterday),
        createdAt: yesterday,
        updatedAt: yesterday,
      ),
      Journal(
        id: 'journal_demo_2',
        title: 'Hal-hal kecil yang baik',
        content:
            'Ngopi bareng teman, selesai membaca satu bab buku, dan '
            'cuacanya enak di sore hari.',
        createdAt: at(4, 20),
        updatedAt: at(4, 20),
      ),
      Journal(
        id: 'journal_demo_3',
        title: 'Memikirkan minggu depan',
        content:
            'Aku ingin mengatur waktu belajar lebih baik supaya tidak terburu-buru. '
            'Mungkin mulai dengan satu target kecil setiap pagi.',
        createdAt: at(9, 22),
        updatedAt: at(9, 22),
      ),
    ]);
    try {
      await _persist();
    } catch (_) {}
  }
}
