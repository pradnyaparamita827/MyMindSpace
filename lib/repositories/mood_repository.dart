import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/date_utils.dart';
import '../models/mood_entry.dart';

/// Repository mood. Data disimpan di memori dan DICADANGKAN ke penyimpanan
/// lokal perangkat (SharedPreferences) per akun, supaya status Daily Check-in
/// tidak hilang saat aplikasi ditutup. Belum memakai backend/Firebase.
class MoodRepository {
  final List<MoodEntry> _entries = [];

  /// Kunci akun aktif (email). null = belum ada sesi, tidak disimpan.
  String? _userKey;

  String get _storageKey => 'mood_entries_$_userKey';

  /// Ganti akun aktif dan muat data milik akun itu dari penyimpanan lokal.
  Future<void> switchUser(String? userKey) async {
    _userKey = userKey?.trim().toLowerCase();
    _entries.clear();
    if (_userKey != null) await _restore();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return;
      final list = jsonDecode(raw) as List<dynamic>;
      for (final item in list) {
        _entries.add(_fromJson(item as Map<String, dynamic>));
      }
    } catch (_) {
      // Data lokal rusak/tidak terbaca: mulai dari kosong, jangan crash.
      _entries.clear();
    }
  }

  /// [throwOnError] true untuk simpan/hapus satu catatan, agar ViewModel bisa
  /// menampilkan pesan gagal yang jelas. Untuk clear/seed, kegagalan diabaikan.
  Future<void> _persist({bool throwOnError = false}) async {
    if (_userKey == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.setString(
        _storageKey,
        jsonEncode(_entries.map(_toJson).toList()),
      );
      if (!ok && throwOnError) throw StateError('persist failed');
    } catch (_) {
      if (throwOnError) rethrow;
    }
  }

  Map<String, dynamic> _toJson(MoodEntry e) => {
    'id': e.id,
    'type': e.entryType,
    'emotions': e.emotions,
    'intensity': e.intensity,
    'triggers': e.triggers,
    'note': e.note,
    'dateKey': e.dateKey,
    'createdAt': e.createdAt.toIso8601String(),
    'updatedAt': e.updatedAt.toIso8601String(),
  };

  MoodEntry _fromJson(Map<String, dynamic> m) => MoodEntry(
    id: m['id'] as String,
    entryType: m['type'] as String,
    emotions: List<String>.from(m['emotions'] as List),
    intensity: m['intensity'] as int,
    triggers: List<String>.from(m['triggers'] as List),
    note: m['note'] as String?,
    dateKey: m['dateKey'] as String,
    createdAt: DateTime.parse(m['createdAt'] as String),
    updatedAt: DateTime.parse(m['updatedAt'] as String),
  );

  Future<List<MoodEntry>> getAll() async {
    final list = List<MoodEntry>.of(_entries)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> save(MoodEntry entry) async {
    _entries.removeWhere((e) => e.id == entry.id);
    _entries.add(entry);
    await _persist(throwOnError: true);
  }

  Future<void> delete(String id) async {
    _entries.removeWhere((e) => e.id == id);
    await _persist(throwOnError: true);
  }

  Future<void> clear() async {
    _entries.clear();
    await _persist();
  }

  /// Data CONTOH 28 hari terakhir, hanya untuk akun demo.
  Future<void> seedDemo() async {
    _entries.clear();
    final rng = Random(42);
    const pools = <List<String>>[
      ['happy'],
      ['calm'],
      ['neutral'],
      ['tired'],
      ['anxious'],
      ['stressed'],
      ['sad'],
      ['angry'],
      ['calm', 'happy'],
      ['anxious', 'tired'],
      ['stressed', 'tired'],
      ['neutral', 'tired'],
    ];
    const triggerIds = [
      'academic',
      'work',
      'family',
      'social',
      'health',
      'personal',
      'other',
    ];
    const notes = <String?>[
      'Hari yang sibuk tapi masih terkendali.',
      'Butuh waktu tenang sebentar.',
      'Ngobrol dengan teman dan jadi lebih lega.',
      'Tugas menumpuk.',
      'Semalam tidur larut.',
      null,
      null,
    ];

    MoodEntry make(String id, String type, DateTime at) {
      final triggers = <String>{triggerIds[rng.nextInt(triggerIds.length)]};
      if (rng.nextDouble() < 0.4) {
        triggers.add(triggerIds[rng.nextInt(triggerIds.length)]);
      }
      return MoodEntry(
        id: id,
        entryType: type,
        emotions: pools[rng.nextInt(pools.length)],
        intensity: 1 + rng.nextInt(5),
        triggers: triggers.toList(),
        note: notes[rng.nextInt(notes.length)],
        dateKey: AppDateUtils.dateKey(at),
        createdAt: at,
        updatedAt: at,
      );
    }

    final today = AppDateUtils.startOfDay(DateTime.now());
    for (var offset = 1; offset <= 28; offset++) {
      final day = DateTime(today.year, today.month, today.day - offset);
      if (offset > 2 && rng.nextDouble() < 0.2) {
        continue; // beberapa hari kosong
      }
      _entries.add(
        make(
          AppDateUtils.dailyEntryId(day),
          'daily',
          DateTime(
            day.year,
            day.month,
            day.day,
            8 + rng.nextInt(3),
            rng.nextInt(60),
          ),
        ),
      );
      if (rng.nextDouble() < 0.35) {
        _entries.add(
          make(
            'quick_${day.millisecondsSinceEpoch}',
            'quick',
            DateTime(
              day.year,
              day.month,
              day.day,
              14 + rng.nextInt(6),
              rng.nextInt(60),
            ),
          ),
        );
      }
    }
    await _persist();
  }
}
