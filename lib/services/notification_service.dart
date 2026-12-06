import '../models/reminder.dart';

/// Pembungkus notifikasi lokal. Implementasi nyata: LocalNotificationService
/// (Android). [NoopNotificationService] dipakai di platform yang belum didukung
/// dan di pengujian.
abstract class NotificationService {
  /// True jika platform ini benar-benar bisa menjadwalkan notifikasi.
  bool get isAvailable;

  /// Meminta izin notifikasi (Android 13+). true jika diizinkan.
  Future<bool> requestPermission();

  /// Menjadwalkan pengingat harian (menggantikan jadwal sebelumnya).
  /// Mengembalikan true jika berhasil dijadwalkan.
  Future<bool> scheduleDaily(Reminder reminder);

  /// Membatalkan pengingat yang terjadwal.
  Future<void> cancel();
}

class NoopNotificationService implements NotificationService {
  const NoopNotificationService();

  @override
  bool get isAvailable => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<bool> scheduleDaily(Reminder reminder) async => false;

  @override
  Future<void> cancel() async {}
}
