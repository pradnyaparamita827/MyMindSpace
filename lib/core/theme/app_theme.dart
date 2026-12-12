import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_dimens.dart';

class AppTheme {
  /// Menerapkan font Nunito ke seluruh TextTheme.
  ///
  /// Sengaja TIDAK memakai GoogleFonts.nunitoTextTheme(...): di google_fonts 9.x
  /// fungsi itu mengembalikan TextTheme milik package:material_ui, sedangkan
  /// ThemeData dari package:flutter/material.dart meminta TextTheme milik SDK.
  /// Kedua class itu berbeda tipe, sehingga muncul error
  /// "TextTheme can't be assigned to TextTheme".
  /// GoogleFonts.nunito(...) hanya mengembalikan TextStyle (tipe yang sama di
  /// mana pun), jadi aman dipakai untuk membangun TextTheme sendiri.
  static TextTheme _nunito(TextTheme t) {
    TextStyle? n(TextStyle? s) =>
        s == null ? null : GoogleFonts.nunito(textStyle: s);
    return t.copyWith(
      displayLarge: n(t.displayLarge),
      displayMedium: n(t.displayMedium),
      displaySmall: n(t.displaySmall),
      headlineLarge: n(t.headlineLarge),
      headlineMedium: n(t.headlineMedium),
      headlineSmall: n(t.headlineSmall),
      titleLarge: n(t.titleLarge),
      titleMedium: n(t.titleMedium),
      titleSmall: n(t.titleSmall),
      bodyLarge: n(t.bodyLarge),
      bodyMedium: n(t.bodyMedium),
      bodySmall: n(t.bodySmall),
      labelLarge: n(t.labelLarge),
      labelMedium: n(t.labelMedium),
      labelSmall: n(t.labelSmall),
    );
  }

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: Colors.white,
          secondary: AppColors.peach,
          onSurface: AppColors.ink,
          error: AppColors.error,
        );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
    );

    return base.copyWith(
      textTheme: _nunito(
        base.textTheme.apply(
          bodyColor: AppColors.ink,
          displayColor: AppColors.ink,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        foregroundColor: AppColors.ink,
        titleTextStyle: GoogleFonts.nunito(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(AppDimens.buttonHeight),
          elevation: 0,
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          minimumSize: const Size.fromHeight(AppDimens.buttonHeight),
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.ink, width: 1.2),
          textStyle: GoogleFonts.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: GoogleFonts.nunito(fontWeight: FontWeight.w800),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        hintStyle: const TextStyle(color: AppColors.inkSoft),
        prefixIconColor: AppColors.inkSoft,
        suffixIconColor: AppColors.inkSoft,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusInput),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusInput),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusInput),
          borderSide: const BorderSide(color: AppColors.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusInput),
          borderSide: const BorderSide(color: AppColors.error, width: 1.6),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: AppColors.primary.withAlpha(45),
        checkmarkColor: AppColors.primary,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelStyle: GoogleFonts.nunito(
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.primary,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.primary,
        inactiveTrackColor: AppColors.primary.withAlpha(50),
        thumbColor: AppColors.primary,
        trackHeight: 6,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: GoogleFonts.nunito(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white.withAlpha(220),
        indicatorColor: AppColors.primary.withAlpha(40),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
