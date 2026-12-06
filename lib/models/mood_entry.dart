class MoodEntry {
  final String id;
  final String entryType; // 'daily' | 'quick'
  final List<String> emotions;
  final int intensity; // 1-5
  final List<String> triggers;
  final String? note;
  final String dateKey; // "2026-11-23"
  final DateTime createdAt;
  final DateTime updatedAt;

  const MoodEntry({
    required this.id,
    required this.entryType,
    required this.emotions,
    required this.intensity,
    required this.triggers,
    this.note,
    required this.dateKey,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isDaily => entryType == 'daily';
}
