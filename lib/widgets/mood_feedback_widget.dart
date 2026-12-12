import 'package:flutter/material.dart';

import '../core/constants/emotions.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../core/utils/activity_recommender.dart';
import '../models/activity.dart';
import '../models/mood_entry.dart';
import 'activity_card.dart';
import 'emotion_face.dart';
import 'soft_card.dart';

/// Isi feedback emosional setelah check-in: sapaan, mood dan intensitas,
/// kalimat empatik, dan satu aktivitas utama.
class MoodFeedbackWidget extends StatelessWidget {
  const MoodFeedbackWidget({
    super.key,
    required this.entry,
    required this.onOpenActivity,
  });

  final MoodEntry entry;
  final void Function(ActivityRecommendation) onOpenActivity;

  @override
  Widget build(BuildContext context) {
    final feedback = ActivityRecommender.feedbackFor(entry);
    final primary = feedback.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final id in entry.emotions.take(3))
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: EmotionFace(emotion: Emotions.byId(id), size: 56),
              ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'Terima kasih sudah check-in hari ini.',
          style: AppText.bodySoft,
        ),
        const SizedBox(height: 4),
        Text(
          feedback.headline,
          style: AppText.h1.copyWith(fontSize: 22, height: 1.25),
        ),
        const SizedBox(height: 14),
        SoftCard(
          color: AppColors.butter.withAlpha(190),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                feedback.message,
                style: AppText.body.copyWith(fontSize: 15, height: 1.5),
              ),
              const SizedBox(height: 10),
              Text(
                feedback.intensityNote,
                style: AppText.caption.copyWith(fontSize: 12.5),
              ),
            ],
          ),
        ),
        if (primary != null) ...[
          const SizedBox(height: 20),
          const Text('Yuk, coba satu aktivitas ini', style: AppText.h2),
          const SizedBox(height: 10),
          _PrimaryActivity(rec: primary, onTap: () => onOpenActivity(primary)),
        ],
      ],
    );
  }
}

class _PrimaryActivity extends StatelessWidget {
  const _PrimaryActivity({required this.rec, required this.onTap});
  final ActivityRecommendation rec;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = rec.activity;
    return SoftCard(
      color: a.color,
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ActivityIllustration(activity: a, size: 96),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title, style: AppText.title),
                const SizedBox(height: 2),
                Text(
                  '${a.minutes} menit | ${a.energy.label}',
                  style: AppText.caption,
                ),
                const SizedBox(height: 6),
                Text(
                  rec.reason,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(fontSize: 12.5),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.ink),
        ],
      ),
    );
  }
}
