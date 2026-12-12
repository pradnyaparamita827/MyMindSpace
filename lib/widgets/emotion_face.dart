import 'package:flutter/material.dart';

import '../core/constants/emotions.dart';

/// Wajah emosi sederhana yang digambar dengan kode (tanpa file gambar).
class EmotionFace extends StatelessWidget {
  const EmotionFace({
    super.key,
    required this.emotion,
    this.size = 56,
    this.color,
    this.featureColor,
  });

  final Emotion emotion;
  final double size;

  /// Opsional: menimpa warna wajah (dipakai pada kartu Check-in).
  final Color? color;

  /// Opsional: warna mulut/alis (dipakai agar tetap terlihat di wajah berwarna gelap).
  final Color? featureColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Wajah ${emotion.label}',
      child: ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color ?? emotion.faceColor,
            borderRadius: BorderRadius.circular(size * 0.36),
          ),
          child: CustomPaint(
            painter: _FacePainter(emotion.mouth, featureColor),
          ),
        ),
      ),
    );
  }
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.mouth, this.feature);
  final MouthType mouth;
  final Color? feature;

  static const _ink = Color(0xFF2B1B17);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = feature ?? _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final white = Paint()..color = Colors.white;
    final dark = Paint()..color = _ink;

    final eyeY = h * 0.42;
    final lx = w * 0.34;
    final rx = w * 0.66;
    final r = w * 0.1;

    if (mouth == MouthType.sleepy) {
      canvas.drawLine(Offset(lx - r, eyeY), Offset(lx + r, eyeY), stroke);
      canvas.drawLine(Offset(rx - r, eyeY), Offset(rx + r, eyeY), stroke);
    } else {
      for (final x in [lx, rx]) {
        canvas.drawCircle(Offset(x, eyeY), r, white);
        canvas.drawCircle(Offset(x, eyeY + r * 0.15), r * 0.5, dark);
      }
    }

    if (mouth == MouthType.angry) {
      canvas.drawLine(
        Offset(lx - r, eyeY - r * 1.6),
        Offset(lx + r, eyeY - r * 0.9),
        stroke,
      );
      canvas.drawLine(
        Offset(rx + r, eyeY - r * 1.6),
        Offset(rx - r, eyeY - r * 0.9),
        stroke,
      );
    }

    final path = Path();
    switch (mouth) {
      case MouthType.smile:
        path.moveTo(w * 0.3, h * 0.62);
        path.quadraticBezierTo(w * 0.5, h * 0.84, w * 0.7, h * 0.62);
        break;
      case MouthType.softSmile:
        path.moveTo(w * 0.38, h * 0.66);
        path.quadraticBezierTo(w * 0.5, h * 0.74, w * 0.62, h * 0.66);
        break;
      case MouthType.flat:
        path.moveTo(w * 0.38, h * 0.68);
        path.lineTo(w * 0.62, h * 0.68);
        break;
      case MouthType.frown:
        path.moveTo(w * 0.34, h * 0.76);
        path.quadraticBezierTo(w * 0.5, h * 0.6, w * 0.66, h * 0.76);
        break;
      case MouthType.wavy:
        path.moveTo(w * 0.3, h * 0.68);
        path.quadraticBezierTo(w * 0.38, h * 0.58, w * 0.46, h * 0.68);
        path.quadraticBezierTo(w * 0.54, h * 0.78, w * 0.62, h * 0.68);
        path.quadraticBezierTo(w * 0.66, h * 0.64, w * 0.7, h * 0.68);
        break;
      case MouthType.tense:
        path.moveTo(w * 0.32, h * 0.68);
        path.lineTo(w * 0.41, h * 0.62);
        path.lineTo(w * 0.5, h * 0.7);
        path.lineTo(w * 0.59, h * 0.62);
        path.lineTo(w * 0.68, h * 0.68);
        break;
      case MouthType.angry:
        path.moveTo(w * 0.36, h * 0.72);
        path.quadraticBezierTo(w * 0.5, h * 0.62, w * 0.64, h * 0.72);
        break;
      case MouthType.sleepy:
        path.addOval(
          Rect.fromCenter(
            center: Offset(w * 0.5, h * 0.7),
            width: w * 0.12,
            height: w * 0.1,
          ),
        );
        break;
    }
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _FacePainter oldDelegate) =>
      oldDelegate.mouth != mouth || oldDelegate.feature != feature;
}
