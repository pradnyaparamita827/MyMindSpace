import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_text.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/gradient_background.dart';

/// Opening Screen: tampil sekali setiap aplikasi diluncurkan (diatur AuthGate).
/// Hanya berisi logo, nama aplikasi, dan tagline.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppDimens.maxContentWidth,
              ),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOut,
                builder: (context, t, child) => Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, 12 * (1 - t)),
                    child: child,
                  ),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppLogo(scale: 1.15),
                      SizedBox(height: 28),
                      Text(
                        AppStrings.appName,
                        textAlign: TextAlign.center,
                        style: AppText.h1,
                      ),
                      SizedBox(height: 8),
                      Text(
                        AppStrings.tagline,
                        textAlign: TextAlign.center,
                        style: AppText.bodySoft,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
