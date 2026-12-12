import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';

enum BannerKind { info, warning, error, success }

/// Kotak pesan singkat (info, peringatan, error, sukses) yang seragam.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.message,
    this.kind = BannerKind.info,
    this.title,
  });

  final String message;
  final BannerKind kind;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final IconData icon;
    switch (kind) {
      case BannerKind.info:
        bg = AppColors.skyBlue.withAlpha(70);
        fg = AppColors.skyDeep;
        icon = Icons.info_outline;
      case BannerKind.warning:
        bg = AppColors.butter;
        fg = AppColors.warning;
        icon = Icons.warning_amber_rounded;
      case BannerKind.error:
        bg = AppColors.error.withAlpha(28);
        fg = AppColors.error;
        icon = Icons.error_outline;
      case BannerKind.success:
        bg = AppColors.limeSoft;
        fg = AppColors.success;
        icon = Icons.check_circle_outline;
    }

    return Semantics(
      liveRegion: kind == BannerKind.error,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: fg, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(title!, style: AppText.title.copyWith(fontSize: 14)),
                  Text(message, style: AppText.body.copyWith(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
