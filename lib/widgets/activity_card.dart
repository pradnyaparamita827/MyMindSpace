import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../core/theme/app_text.dart';
import '../models/activity.dart';

/// Ilustrasi aktivitas dari aset lokal (tersedia offline).
/// Jika aset belum terdaftar di pubspec.yaml, tampil ikon pengganti (tidak crash).
class ActivityIllustration extends StatelessWidget {
  const ActivityIllustration({
    super.key,
    required this.activity,
    this.size = 100,
  });

  final Activity activity;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      activity.assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stack) => Container(
        width: size * 0.8,
        height: size * 0.8,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.spa_outlined,
          size: size * 0.4,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

/// Kartu aktivitas interaktif: ilustrasi, nama, durasi, keterangan singkat,
/// dan penanda bahwa kartu bisa diketuk.
class ActivityCard extends StatelessWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    required this.onTap,
    this.status = ActivityStatus.notTried,
    this.saved = false,
  });

  final Activity activity;
  final VoidCallback onTap;
  final ActivityStatus status;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(AppDimens.radiusCard);
    return Semantics(
      button: true,
      label: '${activity.title}, ${activity.minutes} menit, ${status.label}',
      onTap: onTap,
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: shape,
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: activity.color,
          borderRadius: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 100,
                    width: double.infinity,
                    child: Stack(
                      children: [
                        Center(
                          child: ActivityIllustration(
                            activity: activity,
                            size: 100,
                          ),
                        ),
                        if (status != ActivityStatus.notTried)
                          Positioned(
                            top: 0,
                            left: 0,
                            child: _StatusBadge(status: status),
                          ),
                        if (saved)
                          const Positioned(
                            top: 0,
                            right: 0,
                            child: Icon(
                              Icons.bookmark,
                              size: 20,
                              color: AppColors.primaryDark,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    activity.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title.copyWith(fontSize: 14.5, height: 1.2),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Text(
                      activity.shortDesc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(fontSize: 11.5),
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.timer_outlined,
                        size: 15,
                        color: AppColors.ink,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${activity.minutes} mnt',
                        style: AppText.caption.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final ActivityStatus status;

  @override
  Widget build(BuildContext context) {
    final done = status == ActivityStatus.done;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: done ? AppColors.limeSoft : AppColors.butter,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_circle : Icons.play_circle_fill,
            size: 13,
            color: done ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(width: 3),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: done ? AppColors.success : AppColors.warning,
            ),
          ),
        ],
      ),
    );
  }
}

/// Grid dua kolom berisi [ActivityCard].
class ActivityGrid extends StatelessWidget {
  const ActivityGrid({
    super.key,
    required this.activities,
    required this.onTap,
    this.statusOf,
    this.isSaved,
  });

  final List<Activity> activities;
  final void Function(Activity) onTap;
  final ActivityStatus Function(Activity)? statusOf;
  final bool Function(Activity)? isSaved;

  @override
  Widget build(BuildContext context) {
    // Bagian tetap (ilustrasi + padding) 132, bagian teks 120 yang ikut membesar
    // bila pengguna memperbesar ukuran huruf di perangkat.
    final textScale = (MediaQuery.textScalerOf(context).scale(10) / 10)
        .clamp(1.0, 1.6)
        .toDouble();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: activities.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 132 + 120 * textScale,
      ),
      itemBuilder: (context, i) {
        final a = activities[i];
        return ActivityCard(
          activity: a,
          status: statusOf?.call(a) ?? ActivityStatus.notTried,
          saved: isSaved?.call(a) ?? false,
          onTap: () => onTap(a),
        );
      },
    );
  }
}
