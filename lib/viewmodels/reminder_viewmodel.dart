import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';
import '../models/reminder.dart';
import '../repositories/reminder_repository.dart';
import '../services/notification_service.dart';

/// Menyimpan pengaturan pengingat (per akun) dan menjadwalkan notifikasi lokal.
class ReminderViewModel extends ChangeNotifier {
  ReminderViewModel(this._repo, [NotificationService? service])
      : _service = service ?? const NoopNotificationService();
  final ReminderRepository _repo;
  final NotificationService _service;

  Reminder _reminder = const Reminder();
  bool _scheduled = false;

  Reminder get reminder => _reminder;

  /// False jika platform ini belum mendukung notifikasi (mis. web).
  bool get notificationsAvailable => _service.isAvailable;

  /// True hanya jika pengingat aktif DAN benar-benar terjadwal di perangkat.
  bool get isScheduled => _reminder.isEnabled && _scheduled;

  /// Ganti akun aktif: muat pengaturan akun itu lalu sesuaikan jadwal notifikasi.
  /// null = keluar sesi (jadwal dibatalkan agar tidak bocor ke akun lain).
  Future<void> switchUser(String? userKey) async {
    await _repo.switchUser(userKey);
    _reminder = await _repo.get();
    await _apply();
    notifyListeners();
  }

  /// Mengembalikan pesan jika ada masalah, atau null jika berhasil.
  Future<String?> setEnabled(bool value) async {
    if (value && _service.isAvailable) {
      final granted = await _service.requestPermission();
      if (!granted) {
        return 'Izin notifikasi belum diberikan. Aktifkan izin notifikasi untuk '
            'myMindSpace di pengaturan perangkat.';
      }
    }
    final previous = _reminder;
    _reminder = _reminder.copyWith(isEnabled: value);
    try {
      await _repo.save(_reminder);
    } catch (e) {
      _reminder = previous;
      notifyListeners();
      return describeError(e, 'Pengaturan gagal disimpan. Silakan coba lagi.');
    }
    await _apply();
    notifyListeners();
    if (value && _service.isAvailable && !_scheduled) {
      return 'Pengaturan tersimpan, tetapi notifikasi gagal dijadwalkan.';
    }
    return null;
  }

  Future<String?> setTime(int hour, int minute) async {
    final previous = _reminder;
    _reminder = _reminder.copyWith(hour: hour, minute: minute);
    try {
      await _repo.save(_reminder);
    } catch (e) {
      _reminder = previous;
      notifyListeners();
      return describeError(e, 'Pengaturan gagal disimpan. Silakan coba lagi.');
    }
    await _apply();
    notifyListeners();
    return null;
  }

  Future<void> _apply() async {
    _scheduled = false;
    if (!_service.isAvailable) return;
    if (_reminder.isEnabled) {
      _scheduled = await _service.scheduleDaily(_reminder);
    } else {
      await _service.cancel();
    }
  }

  Future<void> clearAll() async {
    await _repo.clear();
    _reminder = await _repo.get();
    await _apply();
    notifyListeners();
  }
}
