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

  /// Langkah pendukung (membersihkan data, mengisi data contoh) tidak boleh
  /// menggagalkan seluruh sesi, tetapi kegagalannya selalu dicatat.
  Future<void> _attempt(String what, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('SessionHelper: $what gagal: $e');
    }
  }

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
    await _reminder.switchUser(
      email,
    ); // juga menjadwalkan ulang notifikasi akun ini
    await _activity.switchUser(email);
    if (isNew) {
      await _attempt('membersihkan aktivitas', _activity.clearAll);
      await _attempt('membersihkan check-in', _mood.clearAll);
      await _attempt('membersihkan jurnal', _journal.clearAll);
      await _attempt('membersihkan refleksi', _reflection.clearAll);
      await _attempt('membersihkan pengingat', _reminder.clearAll);
    }
    if (isDemo) {
      // Data contoh dibuat oleh server dan hanya jika akun demo masih kosong.
      if (_mood.entries.isEmpty) {
        await _attempt('mengisi mood contoh', _mood.seedDemo);
      }
      if (_journal.items.isEmpty) {
        await _attempt('mengisi jurnal contoh', _journal.seedDemo);
      }
      if (_reflection.items.isEmpty) {
        await _attempt('mengisi refleksi contoh', _reflection.seedDemo);
      }
    }
    // Jika check-in gagal dimuat (mis. server baru menyala), coba sekali lagi
    // sebelum memutuskan apakah Daily Check-in hari ini sudah ada.
    if (_mood.error != null) await _mood.load();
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
    await _attempt('membersihkan check-in', _mood.clearAll);
    await _attempt('membersihkan jurnal', _journal.clearAll);
    await _attempt('membersihkan refleksi', _reflection.clearAll);
    await _attempt('membersihkan pengingat', _reminder.clearAll);
    await _attempt('membersihkan aktivitas', _activity.clearAll);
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
