class Journal {
  final String id;
  final String title;
  final String content;
  final String? moodEntryId;

  /// Tautan ke catatan aktivitas (ActivityLog) jika jurnal dibuat dari aktivitas.
  final String? activityLogId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Journal({
    required this.id,
    required this.title,
    required this.content,
    this.moodEntryId,
    this.activityLogId,
    required this.createdAt,
    required this.updatedAt,
  });
}
