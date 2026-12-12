import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder.dart';
import 'notification_service.dart';

/// Notifikasi lokal harian (Android) memakai flutter_local_notifications.
/// Di web/platform lain [isAvailable] = false (tidak ada jadwal palsu).
class LocalNotificationService implements NotificationService {
  LocalNotificationService();

  static const _notificationId = 1001;
  static const _channelId = 'daily_checkin_reminder';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _supported = false;
  bool _initStarted = false;

  @override
  bool get isAvailable => _supported;

  /// Panggil sekali di main() sebelum runApp.
  Future<void> init() async {
    if (_initStarted) return;
    _initStarted = true;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        settings: const InitializationSettings(android: android),
      );
      _supported = true;
    } catch (e) {
      debugPrint('LocalNotificationService: $e');
      _supported = false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_supported) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    } catch (e) {
      debugPrint('LocalNotificationService: $e');
      return false;
    }
  }

  @override
  Future<bool> scheduleDaily(Reminder reminder) async {
    if (!_supported) return false;
    try {
      // Jadwal terdekat menurut waktu lokal perangkat.
      final now = DateTime.now();
      var next = DateTime(
        now.year,
        now.month,
        now.day,
        reminder.hour,
        reminder.minute,
      );
      if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
      // Disimpan sebagai titik waktu absolut (UTC) lalu diulang setiap hari pada
      // jam yang sama (matchDateTimeComponents.time). Untuk zona waktu tanpa DST
      // (mis. WIB) hasilnya tepat; zona dengan DST bisa bergeser 1 jam.
      final scheduled = tz.TZDateTime.from(next, tz.UTC);

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Pengingat check-in',
          channelDescription: 'Pengingat harian untuk mencatat suasana hati',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

      // Jadwalkan ulang dari nol agar jadwal lama tidak tertinggal.
      await _plugin.cancel(id: _notificationId);
      try {
        await _schedule(
          scheduled,
          details,
          AndroidScheduleMode.exactAllowWhileIdle,
        );
      } on PlatformException {
        // Izin alarm presisi tidak diberikan: pakai jadwal tidak presisi
        // (bisa terlambat beberapa menit), tetap berulang setiap hari.
        await _schedule(
          scheduled,
          details,
          AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
      return true;
    } catch (e) {
      debugPrint('LocalNotificationService: $e');
      return false;
    }
  }

  Future<void> _schedule(
    tz.TZDateTime scheduled,
    NotificationDetails details,
    AndroidScheduleMode mode,
  ) {
    return _plugin.zonedSchedule(
      id: _notificationId,
      title: 'Saatnya check-in',
      body: 'Luangkan satu menit untuk mencatat perasaanmu hari ini.',
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: mode,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() async {
    if (!_supported) return;
    try {
      await _plugin.cancel(id: _notificationId);
    } catch (e) {
      debugPrint('LocalNotificationService: $e');
    }
  }
}
