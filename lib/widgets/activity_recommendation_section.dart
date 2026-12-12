import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/routes/app_routes.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../core/utils/activity_recommender.dart';
import '../models/activity.dart';
import '../models/mood_entry.dart';
import '../viewmodels/activity_viewmodel.dart';
import '../viewmodels/nav_viewmodel.dart';
import '../views/activity/activity_detail_screen.dart';
import 'activity_card.dart';
import 'section_title.dart';
import 'soft_card.dart';

/// Bagian "Rekomendasi untukmu" pada Dashboard.
/// [entry] = check-in terbaru hari ini (null jika belum check-in).
/// Logika rekomendasi ada di [ActivityRecommender], bukan di sini.
class ActivityRecommendationSection extends StatelessWidget {
  const ActivityRecommendationSection({super.key, required this.entry});

  final MoodEntry? entry;

  @override
  Widget build(BuildContext context) {
    final acts = context.watch<ActivityViewModel>();
    final e = entry;
    final List<ActivityRecommendation> recs = e == null
        ? const []
        : ActivityRecommender.forEntry(e);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Rekomendasi untukmu'),
        const Text(
          'Temukan aktivitas kecil yang bisa membantu menjaga perasaanmu hari ini.',
          style: AppText.bodySoft,
        ),
        const SizedBox(height: 14),
        if (e == null)
          SoftCard(
            color: AppColors.butter.withAlpha(170),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Belum ada rekomendasi untuk hari ini. Yuk, kenali perasaanmu melalui check-in terlebih dahulu.',
                  style: AppText.body,
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(170, 46),
                  ),
                  onPressed: () => context.read<NavViewModel>().go(1),
                  child: const Text('Mulai Check-in'),
                ),
              ],
            ),
          )
        else if (recs.isEmpty)
          const SoftCard(
            child: Text(
              'Belum ada rekomendasi yang cocok saat ini. Kamu bisa melihat semua aktivitas di bawah.',
              style: AppText.bodySoft,
            ),
          )
        else
          ActivityGrid(
            activities: [for (final r in recs) r.activity],
            statusOf: (a) => acts.statusOf(a.id, e.id),
            isSaved: (a) => acts.isSaved(a.id),
            onTap: (a) {
              final rec = recs.firstWhere((r) => r.activity.id == a.id);
              Navigator.pushNamed(
                context,
                AppRoutes.activityDetail,
                arguments: ActivityDetailArgs(
                  a.id,
                  moodEntryId: e.id,
                  reason: rec.reason,
                ),
              );
            },
          ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => Navigator.pushNamed(context, AppRoutes.selfCare),
          child: const Text('Lihat Semua Aktivitas'),
        ),
      ],
    );
  }
}
