import 'package:flutter/material.dart';

/// Tingkat tenaga yang dibutuhkan sebuah aktivitas.
enum ActivityEnergy { low, medium, high }

extension ActivityEnergyLabel on ActivityEnergy {
  String get label => switch (this) {
        ActivityEnergy.low => 'Ringan',
        ActivityEnergy.medium => 'Sedang',
        ActivityEnergy.high => 'Aktif',
      };
}

/// Definisi satu aktivitas (data tetap, tersedia offline).
class Activity {
  final String id;
  final String title;
  final String shortDesc;
  final int minutes;
  final String categoryId;
  final ActivityEnergy energy;
  final Color color; // warna latar kartu (pastel)
  final List<String> steps;
  final List<String> benefits;
  final String reasonDefault;

  /// Alasan rekomendasi per id perasaan (jika ada yang lebih spesifik).
  final Map<String, String> reasons;

  const Activity({
    required this.id,
    required this.title,
    required this.shortDesc,
    required this.minutes,
    required this.categoryId,
    required this.energy,
    required this.color,
    required this.steps,
    required this.benefits,
    required this.reasonDefault,
    this.reasons = const {},
  });

  /// Lokasi ilustrasi lokal (didaftarkan di pubspec.yaml).
  String get assetPath => 'assets/activities/$id.png';
}

class ActivityCategory {
  final String id;
  final String label;
  final IconData icon;
  const ActivityCategory(this.id, this.label, this.icon);
}

/// Hasil aturan rekomendasi: aktivitas + alasan untuk pengguna ini.
class ActivityRecommendation {
  final Activity activity;
  final String reason;
  const ActivityRecommendation(this.activity, this.reason);
}

enum ActivityStatus { notTried, inProgress, done }

extension ActivityStatusLabel on ActivityStatus {
  String get label => switch (this) {
        ActivityStatus.notTried => 'Belum dicoba',
        ActivityStatus.inProgress => 'Sedang dilakukan',
        ActivityStatus.done => 'Selesai',
      };
}

/// Catatan satu kali melakukan aktivitas (disimpan permanen per akun).
class ActivityLog {
  final String id;
  final String activityId;

  /// ID check-in yang menjadi konteks rekomendasi (boleh kosong).
  final String? moodEntryId;
  final ActivityStatus status;
  final DateTime? startedAt;
  final DateTime? completedAt;

  /// Perasaan setelah aktivitas (id emosi) yang dicatat sendiri oleh pengguna.
  /// Tidak pernah diisi otomatis.
  final String? afterFeeling;
  final String? afterNote;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ActivityLog({
    required this.id,
    required this.activityId,
    this.moodEntryId,
    required this.status,
    this.startedAt,
    this.completedAt,
    this.afterFeeling,
    this.afterNote,
    required this.createdAt,
    required this.updatedAt,
  });

  ActivityLog copyWith({
    ActivityStatus? status,
    DateTime? startedAt,
    DateTime? completedAt,
    String? afterFeeling,
    String? afterNote,
    DateTime? updatedAt,
  }) =>
      ActivityLog(
        id: id,
        activityId: activityId,
        moodEntryId: moodEntryId,
        status: status ?? this.status,
        startedAt: startedAt ?? this.startedAt,
        completedAt: completedAt ?? this.completedAt,
        afterFeeling: afterFeeling ?? this.afterFeeling,
        afterNote: afterNote ?? this.afterNote,
        createdAt: createdAt,
        updatedAt: updatedAt ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'activityId': activityId,
        'moodEntryId': moodEntryId,
        'status': status.name,
        'startedAt': startedAt?.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
        'afterFeeling': afterFeeling,
        'afterNote': afterNote,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ActivityLog.fromJson(Map<String, dynamic> m) {
    DateTime? date(String key) =>
        m[key] == null ? null : DateTime.parse(m[key] as String);
    return ActivityLog(
      id: m['id'] as String,
      activityId: m['activityId'] as String,
      moodEntryId: m['moodEntryId'] as String?,
      status: ActivityStatus.values.firstWhere(
        (s) => s.name == m['status'],
        orElse: () => ActivityStatus.notTried,
      ),
      startedAt: date('startedAt'),
      completedAt: date('completedAt'),
      afterFeeling: m['afterFeeling'] as String?,
      afterNote: m['afterNote'] as String?,
      createdAt: DateTime.parse(m['createdAt'] as String),
      updatedAt: DateTime.parse(m['updatedAt'] as String),
    );
  }
}
