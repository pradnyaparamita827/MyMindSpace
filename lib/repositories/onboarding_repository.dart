import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan status onboarding di perangkat (bukan di backend).
class OnboardingRepository {
  static const _key = 'onboarding_completed';

  Future<bool> isCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  Future<void> setCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }
}
