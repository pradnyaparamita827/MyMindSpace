import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'repositories/api_activity_repository.dart';
import 'repositories/api_auth_repository.dart';
import 'repositories/api_journal_repository.dart';
import 'repositories/api_mood_repository.dart';
import 'repositories/api_reflection_repository.dart';
import 'repositories/api_reminder_repository.dart';
import 'repositories/onboarding_repository.dart';
import 'viewmodels/activity_viewmodel.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/daily_checkin_viewmodel.dart';
import 'viewmodels/insights_viewmodel.dart';
import 'viewmodels/journal_viewmodel.dart';
import 'viewmodels/mood_viewmodel.dart';
import 'viewmodels/nav_viewmodel.dart';
import 'viewmodels/onboarding_viewmodel.dart';
import 'viewmodels/reflection_viewmodel.dart';
import 'viewmodels/reminder_viewmodel.dart';
import 'services/local_notification_service.dart';
import 'services/notification_service.dart';

// Akun, mood, jurnal, refleksi, pengingat, dan aktivitas disimpan di backend
// (Node.js + PostgreSQL). Hanya status onboarding yang tetap lokal di perangkat.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Data format tanggal Indonesia (hari dan bulan dalam Bahasa Indonesia).
  await initializeDateFormatting('id_ID');
  // Notifikasi lokal (Android). Di platform lain otomatis tidak tersedia.
  final notifications = LocalNotificationService();
  await notifications.init();
  runApp(MyMindSpaceApp(notifications: notifications));
}

class MyMindSpaceApp extends StatelessWidget {
  const MyMindSpaceApp({
    super.key,
    this.notifications = const NoopNotificationService(),
  });

  final NotificationService notifications;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => OnboardingViewModel(OnboardingRepository()),
        ),
        ChangeNotifierProvider(create: (_) => NavViewModel()),
        ChangeNotifierProvider(create: (_) => DailyCheckinViewModel()),
        ChangeNotifierProvider(
          create: (_) => ActivityViewModel(ApiActivityRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) => AuthViewModel(ApiAuthRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) => MoodViewModel(ApiMoodRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) => JournalViewModel(ApiJournalRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) => ReflectionViewModel(ApiReflectionRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ReminderViewModel(ApiReminderRepository(), notifications),
        ),
        ChangeNotifierProvider(create: (_) => InsightsViewModel()),
      ],
      child: MaterialApp(
        title: 'myMindSpace',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.root,
        onGenerateRoute: AppRoutes.onGenerateRoute,
      ),
    );
  }
}
