import 'package:flutter/material.dart';

/// Bentuk mulut untuk wajah emosi (digambar dengan CustomPaint).
enum MouthType { smile, softSmile, flat, frown, wavy, tense, angry, sleepy }

class Emotion {
  final String id; // nilai yang disimpan di database (jangan diubah)
  final String label; // tulisan di layar
  final Color cardColor; // warna kartu pastel
  final Color faceColor; // warna wajah
  final MouthType mouth;

  /// Warna khusus kartu pada halaman Check-in (lebih berani dan colorful).
  /// [boldColor] = latar kartu, [boldFace] = warna wajah di atas kartu,
  /// [onBold] = warna teks/ikon di atas kartu (dipilih agar kontras).
  final Color boldColor;
  final Color boldFace;

  /// Warna mulut/alis pada wajah di kartu (terang jika wajah gelap, gelap jika wajah terang).
  final Color boldFeature;
  final Color onBold;

  const Emotion(
    this.id,
    this.label,
    this.cardColor,
    this.faceColor,
    this.mouth, {
    required this.boldColor,
    required this.boldFace,
    required this.boldFeature,
    required this.onBold,
  });
}

class Emotions {
  static const _ink = Color(0xFF3B2A20);

  static const all = <Emotion>[
    Emotion(
      'happy',
      'Senang',
      Color(0xFFFBF3A6),
      Color(0xFFFFC53D),
      MouthType.smile,
      boldColor: Color(0xFFFFE680),
      boldFace: Color(0xFFFF5A1F),
      boldFeature: _ink,
      onBold: _ink,
    ),
    Emotion(
      'calm',
      'Tenang',
      Color(0xFFD3E4FB),
      Color(0xFF86B4F0),
      MouthType.softSmile,
      boldColor: Color(0xFFC9E6F7),
      boldFace: Color(0xFF3F6648),
      boldFeature: Color(0xFFFFF3D6),
      onBold: _ink,
    ),
    Emotion(
      'neutral',
      'Biasa saja',
      Color(0xFFEFE6DA),
      Color(0xFFD2BFA8),
      MouthType.flat,
      boldColor: Color(0xFF52757F),
      boldFace: Color(0xFFE6CF4A),
      boldFeature: _ink,
      onBold: Colors.white,
    ),
    Emotion(
      'sad',
      'Sedih',
      Color(0xFFCFDDF5),
      Color(0xFF7A9BE0),
      MouthType.frown,
      boldColor: Color(0xFFC9D6FF),
      boldFace: Color(0xFF3A4F96),
      boldFeature: Color(0xFFFFF3D6),
      onBold: _ink,
    ),
    Emotion(
      'anxious',
      'Cemas',
      Color(0xFFE6F0B8),
      Color(0xFFB5CC4A),
      MouthType.wavy,
      boldColor: Color(0xFFCFD68A),
      boldFace: Color(0xFF7A1040),
      boldFeature: Color(0xFFFFF3D6),
      onBold: _ink,
    ),
    Emotion(
      'stressed',
      'Tertekan',
      Color(0xFFFFD2B5),
      Color(0xFFFF8F4F),
      MouthType.tense,
      boldColor: Color(0xFFFF6347),
      boldFace: Color(0xFFF2D9FF),
      boldFeature: _ink,
      onBold: _ink,
    ),
    Emotion(
      'angry',
      'Marah',
      Color(0xFFF8C2B4),
      Color(0xFFF0553F),
      MouthType.angry,
      boldColor: Color(0xFFCC1428),
      boldFace: Color(0xFFF8A5B8),
      boldFeature: _ink,
      onBold: Colors.white,
    ),
    Emotion(
      'tired',
      'Lelah',
      Color(0xFFF3DCC8),
      Color(0xFFD9A47F),
      MouthType.sleepy,
      boldColor: Color(0xFFF985B3),
      boldFace: Color(0xFF7A4116),
      boldFeature: Color(0xFFFFF3D6),
      onBold: _ink,
    ),
  ];

  static Emotion byId(String id) =>
      all.firstWhere((e) => e.id == id, orElse: () => all[2]);

  /// Emosi yang terasa berat. Dipakai untuk pesan lembut di Insights.
  static const heavyIds = <String>['sad', 'anxious', 'stressed', 'angry'];
}

/// Keterangan singkat untuk setiap tingkat intensitas (1-5).
const intensityDescriptions = <String>[
  'Nyaris tidak terasa dan tidak mengganggu aktivitas.',
  'Terasa ringan dan mudah diabaikan.',
  'Cukup terasa, kadang menyita perhatian.',
  'Kuat dan mulai memengaruhi aktivitasmu.',
  'Sangat kuat dan sulit diabaikan.',
];

const intensityLabels = <String>[
  'Sangat rendah',
  'Rendah',
  'Sedang',
  'Tinggi',
  'Sangat tinggi',
];
