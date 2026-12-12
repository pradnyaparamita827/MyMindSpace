import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_dimens.dart';
import '../core/theme/app_text.dart';

/// Judul besar dua gaya (tipis + tebal) seperti pada referensi desain.
/// Ukuran font mengikuti lebar layar (22-28) agar muat di layar mobile kecil
/// dan tidak terlalu besar. [light] boleh kosong untuk judul satu baris.
class PageHeading extends StatelessWidget {
  const PageHeading({super.key, this.light = '', required this.bold});
  final String light;
  final String bold;

  @override
  Widget build(BuildContext context) {
    final width = math.min(
      MediaQuery.sizeOf(context).width,
      AppDimens.maxContentWidth,
    );
    final size = (width * 0.068).clamp(22.0, 28.0).toDouble();

    return Semantics(
      header: true,
      label: light.isEmpty ? bold : '$light $bold',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          style: AppText.h1.copyWith(fontSize: size, height: 1.2),
          children: [
            if (light.isNotEmpty)
              TextSpan(
                text: '$light\n',
                style: const TextStyle(fontWeight: FontWeight.w300),
              ),
            TextSpan(
              text: bold,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
