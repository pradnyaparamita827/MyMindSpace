import 'package:flutter/material.dart';

import '../core/constants/emotions.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../core/utils/date_utils.dart';
import '../models/mood_entry.dart';
import 'emotion_face.dart';
import 'soft_card.dart';

class MoodTile extends StatelessWidget {
  const MoodTile({super.key, required this.entry, this.onTap});

  final MoodEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final first = Emotions.byId(entry.emotions.first);
    final title = entry.emotions
        .map((id) => Emotions.byId(id).label)
        .join(' & ');
    final type = entry.isDaily ? 'Harian' : 'Cepat';
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          EmotionFace(emotion: first, size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title,
                ),
                const SizedBox(height: 2),
                Text(
                  '$type  |  ${AppDateUtils.formatTime(entry.createdAt)}  |  ${entry.intensity}/5',
                  style: AppText.caption,
                ),
                if (entry.note != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    entry.note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.inkSoft),
        ],
      ),
    );
  }
}
