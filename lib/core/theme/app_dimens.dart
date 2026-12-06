import 'package:flutter/widgets.dart';

/// Ukuran dan jarak yang dipakai bersama agar tampilan konsisten.
class AppDimens {
  // Radius
  static const double radiusCard = 24;
  static const double radiusTile = 26;
  static const double radiusInput = 20;
  static const double radiusSmall = 14;

  // Jarak
  static const double gapXs = 4;
  static const double gapSm = 8;
  static const double gapMd = 12;
  static const double gapLg = 16;
  static const double gapXl = 24;

  // Tombol
  static const double buttonHeight = 54;

  // Jarak antara header halaman dan konten di bawahnya
  static const double headerGap = 16;

  // Ikon
  static const double iconSm = 18;
  static const double iconMd = 24;

  // Lebar maksimum konten (agar rapi di layar lebar / Chrome)
  static const double maxContentWidth = 560;

  // Padding halaman
  static const EdgeInsets page = EdgeInsets.fromLTRB(20, 16, 20, 28);
  static const EdgeInsets pageTight = EdgeInsets.fromLTRB(20, 8, 20, 28);
}
