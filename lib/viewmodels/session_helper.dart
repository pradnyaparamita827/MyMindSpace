import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'activity_viewmodel.dart';
import 'daily_checkin_viewmodel.dart';
import 'journal_viewmodel.dart';
import 'mood_viewmodel.dart';
import 'nav_viewmodel.dart';
import 'reflection_viewmodel.dart';
import 'reminder_viewmodel.dart';

/// Membantu memulai/mengakhiri sesi akun (memuat data, mengisi data contoh,
/// dan menentukan apakah onboarding Mood Check-in harian perlu tampil).
/// Dibuat dari BuildContext SEBELUM proses async, sehingga tetap aman dipakai
/// walaupun layar sudah berganti setelah login.
class SessionHelper {
  SessionHelper._(
    this._mood,
    this._journal,
    this._reflection,
    this._reminder,
    this._nav,
    this._daily,
    this._activity,
  );

  factory SessionHelper.of(BuildContext context) => SessionHelper._(
        context.read<MoodViewModel>(),
        context.read<JournalViewModel>(),
        context.read<ReflectionViewModel>(),
        context.read<ReminderViewModel>(),
        context.read<NavViewModel>(),
        context.read<DailyCheckinViewModel>(),
        context.read<ActivityViewModel>(),
      );

  final MoodViewModel _mood;
  final JournalViewModel _journal;
  final ReflectionViewModel _reflection;
  final ReminderViewModel _reminder;
  final NavViewModel _nav;
  final DailyCheckinViewModel _daily;
  final ActivityViewModel _activity;

  /// Dipanggil setelah login/daftar berhasil.
  /// - Memuat data mood milik akun dari penyimpanan lokal.
  /// - [isNew]: akun baru, mulai dari data kosong.
  /// - [isDemo]: akun demo, isi data CONTOH hanya jika belum ada data.
  /// - Lalu memeriksa apakah Daily Check-in hari ini (tanggal lokal) sudah ada.
  Future<void> startSession({
    required String email,
    bool isNew = false,
    bool isDemo = false,
  }) async {
    // Semua data dimuat PER AKUN (mood, jurnal, refleksi, pengingat).
    await _mood.switchUser(email);
    await _journal.switchUser(email);
    await _reflection.switchUser(email);
    await _reminder.switchUser(email); // juga menjadwalkan ulang notifikasi akun ini
    await _activity.switchUser(email);
    if (isNew) {
      await _activity.clearAll();
      await _mood.clearAll();
      await _journal.clearAll();
      await _reflection.clearAll();
      await _reminder.clearAll();
    }
    if (isDemo) {
      // Data contoh hanya diisi jika akun demo masih kosong (tidak menimpa data demo).
      if (_mood.entries.isEmpty) await _mood.seedDemo();
      if (_journal.items.isEmpty) await _journal.seedDemo();
      if (_reflection.items.isEmpty) await _reflection.seedDemo();
    }
    _nav.go(0);
    _daily.evaluate(hasTodayDaily: _mood.todayDaily != null);
  }

  /// Dipanggil saat keluar akun.
  Future<void> endSession() async {
    _daily.reset();
    // Kosongkan data di memori dan batalkan notifikasi akun ini,
    // agar tidak tampil pada sesi akun berikutnya.
    await _mood.switchUser(null);
    await _journal.switchUser(null);
    await _reflection.switchUser(null);
    await _reminder.switchUser(null);
    await _activity.switchUser(null);
  }

  /// Menghapus semua data (hapus akun).
  Future<void> resetAll() async {
    await _mood.clearAll();
    await _journal.clearAll();
    await _reflection.clearAll();
    await _reminder.clearAll();
    await _activity.clearAll();
    _nav.go(0);
    _daily.reset();
    await _mood.switchUser(null);
    await _journal.switchUser(null);
    await _reflection.switchUser(null);
    await _reminder.switchUser(null);
    await _activity.switchUser(null);
  }

  void goHome() => _nav.go(0);
}
