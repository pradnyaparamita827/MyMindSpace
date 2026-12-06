import 'package:flutter/material.dart';

/// Satu-satunya tempat mendefinisikan warna myMindSpace.
/// Semua halaman memakai warna dari sini (jangan menulis warna acak di layar).
///
/// Konsep: colorful, warm, friendly, clean, gender-neutral.
/// Oranye hangat sebagai warna utama, krem sebagai latar, aksen cerah dipakai
/// secukupnya (bukan memenuhi seluruh background).
class AppColors {
  // Warna utama
  static const primary = Color(0xFFF26A2E); // Warm Orange
  static const primaryDark = Color(0xFFC9501A); // oranye gelap untuk teks kecil
  static const primarySoft = Color(0xFFFFE3D1);

  // Aksen
  static const peach = Color(0xFFFFC5A8); // Soft Peach (secondary)
  static const skyBlue = Color(0xFFA7C5FA); // Accent 1
  static const skyDeep = Color(0xFF3F72C4); // biru lebih tua untuk ikon/teks
  static const butter = Color(0xFFFBF5A8); // Accent 2
  static const lime = Color(0xFFC4E04F); // Accent 3
  static const limeSoft = Color(0xFFE6F0B8);
  static const maroon = Color(0xFF6B0004);

  /// Hanya aksen kecil (tidak dipakai sebagai warna dominan).
  static const lilac = Color(0xFFD9A5E0);

  // Teks
  static const ink = Color(0xFF3B2A20); // Dark Brown
  static const inkSoft = Color(0xFF7A6558); // Soft Brown

  // Permukaan
  static const background = Color(0xFFFFF7EC); // Warm Cream
  static const surface = Colors.white; // Card
  static const darkCard = Color(0xFF3B2A20);

  // Status
  static const error = Color(0xFFC0392B);
  static const warning = Color(0xFF9A6A00);
  static const success = Color(0xFF4F7A1C);

  // Latar gradien (krem -> krem peach -> biru muda lembut)
  static const gradientTop = background;
  static const gradientMid = Color(0xFFFFEEDD);
  static const gradientBottom = Color(0xFFE9F1FC);
}
