import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/daily_checkin_viewmodel.dart';
import '../../repositories/auth_repository.dart';
import '../../viewmodels/mood_viewmodel.dart';
import '../../viewmodels/session_helper.dart';
import '../../viewmodels/onboarding_viewmodel.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/loading_view.dart';
import '../home/main_shell.dart';
import '../mood/checkin_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../splash/splash_screen.dart';
import 'login_screen.dart';

/// Penentu halaman awal:
/// onboarding aplikasi (sekali) -> login -> onboarding Mood Check-in harian
/// (hanya jika belum check-in hari ini) -> MainShell (Beranda).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> with WidgetsBindingObserver {
  /// Lama minimum Opening Screen tampil. AuthGate hanya dibuat sekali per
  /// peluncuran aplikasi, jadi Opening Screen tidak muncul lagi saat pindah halaman.
  static const _splashDuration = Duration(milliseconds: 2200);
  bool _splashDone = false;

  /// Mencegah sesi dimulai dua kali.
  bool _startingSession = false;

  /// Mencegah pembersihan sesi berjalan dua kali.
  bool _endingSession = false;

  /// Memeriksa ulang Daily Check-in tepat setelah tengah malam (waktu lokal)
  /// untuk aplikasi yang dibiarkan terbuka melewati pergantian tanggal.
  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightCheck();
    Future<void>.delayed(_splashDuration, () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _scheduleMidnightCheck() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 1);
    _midnightTimer = Timer(nextMidnight.difference(now), () {
      if (!mounted) return;
      _recheckToday();
      _scheduleMidnightCheck();
    });
  }

  /// Saat aplikasi dibuka kembali (mis. besok harinya), periksa lagi apakah
  /// Daily Check-in untuk tanggal lokal hari ini sudah ada.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    _recheckToday();
    // Timer bisa tertunda saat aplikasi di latar belakang: pasang ulang.
    _scheduleMidnightCheck();
  }

  /// Menyamakan status onboarding harian dengan tanggal lokal saat ini.
  void _recheckToday() {
    final loggedIn = context.read<AuthViewModel>().isLoggedIn;
    final daily = context.read<DailyCheckinViewModel>();
    if (!loggedIn || !daily.ready) return;
    final hasToday = context.read<MoodViewModel>().todayDaily != null;
    if (hasToday == !daily.pending) return; // status tidak berubah
    daily.evaluate(hasTodayDaily: hasToday);
  }

  /// Memulai sesi akun yang sedang login (login baru, registrasi, atau sesi
  /// yang dipulihkan saat aplikasi dibuka): muat data akun lalu tentukan
  /// apakah check-in harian perlu tampil.
  void _ensureSession() {
    if (_startingSession) return;
    _startingSession = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final auth = context.read<AuthViewModel>();
      final user = auth.user;
      if (user == null) {
        _startingSession = false;
        return;
      }
      final isNew = auth.consumeJustRegistered();
      final session = SessionHelper.of(context);
      await session.startSession(
        email: user.email,
        isNew: isNew,
        isDemo: user.email == AuthRepository.demoEmail,
      );
      _startingSession = false;
    });
  }

  /// Pengguna terlempar ke login tanpa menekan "Keluar" (mis. token kedaluwarsa):
  /// kosongkan data akun tadi dari memori dan batalkan notifikasinya, agar tidak
  /// tampil pada akun berikutnya. (Jalur "Keluar" biasa sudah melakukannya sendiri.)
  void _endStaleSession() {
    if (_endingSession || !context.read<DailyCheckinViewModel>().ready) return;
    _endingSession = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _endingSession = false;
        return;
      }
      final session = SessionHelper.of(context);
      await session.endSession();
      _endingSession = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingViewModel>();
    final auth = context.watch<AuthViewModel>();
    final loggedIn = auth.isLoggedIn;

    // 1. Opening Screen (juga menunggu status onboarding selesai dibaca).
    if (!_splashDone || !onboarding.loaded || !auth.restored) {
      return const SplashScreen();
    }
    // 2. Onboarding belum selesai -> onboarding.
    // 3. Belum login -> Login. 4. Belum check-in hari ini -> Check-in harian.
    // 5. Sudah check-in -> Beranda.
    if (!onboarding.completed) return const OnboardingScreen();
    if (!loggedIn) {
      _endStaleSession();
      return const LoginScreen();
    }

    final daily = context.watch<DailyCheckinViewModel>();
    if (!daily.ready) {
      _ensureSession();
      return const _Splash();
    }
    if (daily.pending) return const CheckinScreen(onboarding: true);
    return const MainShell();
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const GradientBackground(
      child: Scaffold(backgroundColor: Colors.transparent, body: LoadingView()),
    );
  }
}
