import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Gaya teks standar. Font Nunito diterapkan lewat AppTheme.
class AppText {
  static const h1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.15,
    color: AppColors.ink,
  );
  static const h2 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );
  static const title = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontSize: 14,
    height: 1.4,
    color: AppColors.ink,
  );
  static const bodySoft = TextStyle(
    fontSize: 14,
    height: 1.4,
    color: AppColors.inkSoft,
  );
  static const caption = TextStyle(
    fontSize: 12,
    height: 1.35,
    color: AppColors.inkSoft,
  );
}
