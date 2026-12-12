import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/activity_data.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/activity_recommender.dart';
import '../../models/activity.dart';
import '../../models/mood_entry.dart';
import '../../viewmodels/activity_viewmodel.dart';
import '../../viewmodels/mood_viewmodel.dart';
import '../../viewmodels/nav_viewmodel.dart';
import '../../widgets/activity_card.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/section_title.dart';
import '../activity/activity_detail_screen.dart';

/// Self-Care: semua aktivitas, dengan rekomendasi untuk check-in terbaru hari ini,
/// aktivitas tersimpan, dan filter kategori. Dibuka dari "Lihat Semua Aktivitas".
class SelfCareScreen extends StatefulWidget {
  const SelfCareScreen({super.key});

  @override
  State<SelfCareScreen> createState() => _SelfCareScreenState();
}

class _SelfCareScreenState extends State<SelfCareScreen> {
  String? _category; // null = semua

  MoodEntry? _latestToday(MoodViewModel mood) {
    final list = mood.entriesOn(DateTime.now());
    if (list.isEmpty) return null;
    return list.reduce((a, b) => a.updatedAt.isAfter(b.updatedAt) ? a : b);
  }

  void _open(Activity a, {String? moodEntryId, String? reason}) {
    Navigator.pushNamed(
      context,
      AppRoutes.activityDetail,
      arguments: ActivityDetailArgs(
        a.id,
        moodEntryId: moodEntryId,
        reason: reason,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodViewModel>();
    final acts = context.watch<ActivityViewModel>();
    final entry = _latestToday(mood);
    final recs = entry == null
        ? const <ActivityRecommendation>[]
        : ActivityRecommender.forEntry(entry, limit: 8);
    final saved = [
      for (final id in acts.savedIds)
        if (ActivityData.byId(id) != null) ActivityData.byId(id)!,
    ];
    final shown = _category == null
        ? ActivityData.all
        : ActivityData.inCategory(_category!);

    return AppScaffold(
      title: 'Self-Care',
      body: ListView(
        padding: AppDimens.pageTight,
        children: [
          const Text(
            'Hal-hal kecil yang bisa kamu coba. Pilih yang terasa cocok untukmu hari ini.',
            style: AppText.bodySoft,
          ),
          if (entry != null && recs.isNotEmpty) ...[
            const SectionTitle('Untuk perasaanmu saat ini'),
            ActivityGrid(
              activities: [for (final r in recs) r.activity],
              statusOf: (a) => acts.statusOf(a.id, entry.id),
              isSaved: (a) => acts.isSaved(a.id),
              onTap: (a) => _open(
                a,
                moodEntryId: entry.id,
                reason: recs.firstWhere((r) => r.activity.id == a.id).reason,
              ),
            ),
          ] else ...[
            const SectionTitle('Rekomendasi untukmu'),
            const InfoBanner(
              message: 'Belum ada rekomendasi untuk hari ini. Yuk, kenali perasaanmu melalui check-in terlebih dahulu.',
              kind: BannerKind.info,
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () {
                final nav = context.read<NavViewModel>();
                Navigator.of(context).popUntil((r) => r.isFirst);
                nav.go(1);
              },
              child: const Text('Mulai Check-in'),
            ),
          ],
          if (saved.isNotEmpty) ...[
            const SectionTitle('Aktivitas tersimpan'),
            ActivityGrid(
              activities: saved,
              statusOf: (a) => acts.statusOf(a.id, null),
              isSaved: (a) => true,
              onTap: _open,
            ),
          ],
          const SectionTitle('Semua aktivitas'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: _category == null,
                onSelected: (_) => setState(() => _category = null),
              ),
              for (final c in ActivityData.categories)
                ChoiceChip(
                  avatar: Icon(c.icon, size: 18),
                  label: Text(c.label),
                  selected: _category == c.id,
                  onSelected: (_) => setState(() => _category = c.id),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ActivityGrid(
            activities: shown,
            statusOf: (a) => acts.statusOf(a.id, null),
            isSaved: (a) => acts.isSaved(a.id),
            onTap: _open,
          ),
          const SizedBox(height: 16),
          const InfoBanner(
            message:
                'Ini hanya ide umum, bukan saran medis atau terapi, dan bukan pengganti '
                'bantuan profesional. Jika kamu merasa kewalahan dalam waktu lama, '
                'pertimbangkan bercerita kepada orang yang kamu percaya atau tenaga profesional.',
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              final nav = context.read<NavViewModel>();
              Navigator.of(context).popUntil((r) => r.isFirst);
              nav.go(0);
            },
            icon: const Icon(Icons.home_outlined),
            label: const Text('Kembali ke Beranda'),
          ),
        ],
      ),
    );
  }
}
