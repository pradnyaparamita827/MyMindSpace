import 'dart:convert';

import '../models/journal.dart';
import '../models/mood_entry.dart';
import '../models/reflection.dart';

/// Membuat data ekspor (JSON) dari data akun yang sedang login.
/// Hanya menerima data yang sudah dimuat untuk akun aktif, sehingga
/// data akun lain tidak pernah ikut terekspor.
class ExportService {
  static String buildJson({
    required String name,
    required String email,
    required List<MoodEntry> moods,
    required List<Journal> journals,
    required List<Reflection> reflections,
    DateTime? now,
  }) {
    final data = {
      'app': 'myMindSpace',
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'account': {'name': name, 'email': email},
      'moodEntries': [
        for (final e in moods)
          {
            'id': e.id,
            'type': e.entryType,
            'emotions': e.emotions,
            'intensity': e.intensity,
            'triggers': e.triggers,
            'note': e.note,
            'date': e.dateKey,
            'createdAt': e.createdAt.toIso8601String(),
            'updatedAt': e.updatedAt.toIso8601String(),
          },
      ],
      'journals': [
        for (final j in journals)
          {
            'id': j.id,
            'title': j.title,
            'content': j.content,
            'moodEntryId': j.moodEntryId,
            'createdAt': j.createdAt.toIso8601String(),
            'updatedAt': j.updatedAt.toIso8601String(),
          },
      ],
      'reflections': [
        for (final r in reflections)
          {
            'id': r.id,
            'question': r.question,
            'answer': r.answer,
            'date': r.dateKey,
            'createdAt': r.createdAt.toIso8601String(),
          },
      ],
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }
}
