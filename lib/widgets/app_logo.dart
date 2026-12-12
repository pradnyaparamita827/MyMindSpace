import 'package:flutter/material.dart';

import '../core/constants/emotions.dart';
import 'emotion_face.dart';

/// Logo myMindSpace: tiga ikon wajah emosi (tenang, senang, tertekan).
/// Dipakai di Opening Screen dan halaman Login agar logonya selalu sama.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.scale = 1});

  /// Pengali ukuran (1 = ukuran standar).
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Logo myMindSpace',
      image: true,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            EmotionFace(emotion: Emotions.byId('calm'), size: 52 * scale),
            SizedBox(width: 8 * scale),
            EmotionFace(emotion: Emotions.byId('happy'), size: 88 * scale),
            SizedBox(width: 8 * scale),
            EmotionFace(emotion: Emotions.byId('stressed'), size: 52 * scale),
          ],
        ),
      ),
    );
  }
}
