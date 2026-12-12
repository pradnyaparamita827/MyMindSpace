import 'package:flutter/foundation.dart';

import '../repositories/onboarding_repository.dart';

class OnboardingViewModel extends ChangeNotifier {
  OnboardingViewModel(this._repo) {
    load();
  }
  final OnboardingRepository _repo;

  bool _loaded = false;
  bool _completed = false;

  /// False selama status masih dibaca dari penyimpanan lokal.
  bool get loaded => _loaded;
  bool get completed => _completed;

  Future<void> load() async {
    try {
      _completed = await _repo.isCompleted();
    } catch (e) {
      debugPrint('OnboardingViewModel: $e');
      // Jika penyimpanan gagal dibaca, anggap belum selesai.
      _completed = false;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> complete() async {
    _completed = true;
    notifyListeners();
    try {
      await _repo.setCompleted();
    } catch (e) {
      debugPrint('OnboardingViewModel: $e');
      // Gagal menyimpan tidak menghalangi pengguna masuk ke aplikasi.
    }
  }
}
