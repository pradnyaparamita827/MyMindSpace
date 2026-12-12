import 'package:flutter/material.dart';

import '../../views/activity/activity_detail_screen.dart';
import '../../views/auth/auth_gate.dart';
import '../../views/auth/forgot_password_screen.dart';
import '../../views/auth/register_screen.dart';
import '../../views/history/history_screen.dart';
import '../../views/history/mood_detail_screen.dart';
import '../../views/mood/mood_feedback_screen.dart';
import '../../views/onboarding/onboarding_screen.dart';
import '../../views/profile/edit_profile_screen.dart';
import '../../views/profile/privacy_screen.dart';
import '../../views/profile/reminder_settings_screen.dart';
import '../../views/reflection/reflection_screen.dart';
import '../../views/reflection/self_care_screen.dart';

class AppRoutes {
  static const root = '/';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const activityDetail =
      '/activity-detail'; // argumen: ActivityDetailArgs
  static const moodFeedback = '/mood-feedback'; // argumen: String entryId
  static const onboarding = '/onboarding'; // dibuka ulang dari Profil
  static const history = '/history';
  static const moodDetail = '/mood-detail'; // argumen: String entryId
  static const reflection = '/reflection';
  static const selfCare = '/self-care';
  static const reminder = '/reminder';
  static const editProfile = '/edit-profile';
  static const privacy = '/privacy';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final Widget page;
    switch (settings.name) {
      case register:
        page = const RegisterScreen();
        break;
      case forgotPassword:
        page = const ForgotPasswordScreen();
        break;
      case onboarding:
        page = const OnboardingScreen(replay: true);
        break;
      case history:
        page = const HistoryScreen();
        break;
      case activityDetail:
        page = ActivityDetailScreen(
          args: settings.arguments as ActivityDetailArgs,
        );
        break;
      case moodFeedback:
        page = MoodFeedbackScreen(entryId: settings.arguments as String);
        break;
      case moodDetail:
        page = MoodDetailScreen(entryId: settings.arguments as String);
        break;
      case reflection:
        page = const ReflectionScreen();
        break;
      case selfCare:
        page = const SelfCareScreen();
        break;
      case reminder:
        page = const ReminderSettingsScreen();
        break;
      case editProfile:
        page = const EditProfileScreen();
        break;
      case privacy:
        page = const PrivacyScreen();
        break;
      case root:
      default:
        page = const AuthGate();
    }
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}
