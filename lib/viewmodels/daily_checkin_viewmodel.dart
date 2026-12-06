import 'package:flutter/foundation.dart';

/// Menentukan apakah onboarding Mood Check-in harian harus ditampilkan.
///
/// Dievaluasi saat sesi dimulai (login/daftar) dan saat aplikasi dibuka
/// kembali dari latar belakang (mis. setelah pergantian hari). Penentu utama
/// adalah ada/tidaknya Daily Check-in untuk TANGGAL LOKAL hari ini
/// (MoodViewModel.todayDaily), bukan sekadar membandingkan jam.
class DailyCheckinViewModel extends ChangeNotifier {
  bool _ready = false;
  bool _pending = false;

  /// False selama status hari ini belum selesai dihitung.
  bool get ready => _ready;

  /// True jika pengguna belum check-in hari ini (tampilkan onboarding).
  bool get pending => _pending;

  void evaluate({required bool hasTodayDaily}) {
    _ready = true;
    _pending = !hasTodayDaily;
    notifyListeners();
  }

  /// Dipanggil setelah Daily Check-in tersimpan.
  void markDone() {
    if (_ready && !_pending) return;
    _ready = true;
    _pending = false;
    notifyListeners();
  }

  void reset() {
    _ready = false;
    _pending = false;
    notifyListeners();
  }
}
