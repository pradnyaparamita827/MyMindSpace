import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/emotions.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/date_utils.dart';
import '../../models/mood_entry.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/mood_viewmodel.dart';
import '../../viewmodels/nav_viewmodel.dart';
import '../../viewmodels/reflection_viewmodel.dart';
import '../../widgets/activity_recommendation_section.dart';
import '../../widgets/emotion_face.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/section_title.dart';
import '../../widgets/segmented_pills.dart';
import '../../widgets/soft_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _period = 0; // 0 = Hari, 1 = Minggu, 2 = Bulan

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodViewModel>();
    final user = context.watch<AuthViewModel>().user;
    final reflection = context.watch<ReflectionViewModel>();
    final nav = context.read<NavViewModel>();

    if (mood.loading) return const LoadingView();
    if (mood.error != null) {
      return ErrorState(message: mood.error!, onRetry: mood.load);
    }

    final now = DateTime.now();
    final today = AppDateUtils.startOfDay(now);
    final DateTime start = switch (_period) {
      0 => today,
      1 => DateTime(today.year, today.month, today.day - 6), // 7 hari terakhir
      _ => DateTime(now.year, now.month, 1), // bulan berjalan
    };
    // Sumber data sama dengan halaman Check-in (MoodViewModel).
    final stats = mood.statsBetween(start, today);
    final avg = stats.average;
    final periodLabel = ['hari ini', '7 hari terakhir', 'bulan ini'][_period];

    final todayEntries = mood.entriesOn(now);
    final MoodEntry? todayMood = todayEntries.isEmpty
        ? null
        : todayEntries.first;
    final answered = reflection.todayReflection != null;
    final name = user?.name ?? '';

    return ListView(
      padding: AppDimens.page,
      children: [
        // Header: sapaan + tanggal
        Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.primary,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppDateUtils.greeting(), style: AppText.caption),
                  Text(
                    name.isNotEmpty ? name : 'Teman',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.h2.copyWith(fontSize: 22),
                  ),
                  Text(AppDateUtils.formatFull(now), style: AppText.caption),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Pengaturan pengingat',
              style: IconButton.styleFrom(backgroundColor: Colors.white),
              onPressed: () => Navigator.pushNamed(context, AppRoutes.reminder),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
          ],
        ),
        const SizedBox(height: AppDimens.headerGap),

        // Aksi utama: check-in hari ini
        _TodayMoodCard(
          entry: todayMood,
          onCheckin: () => nav.go(1),
          onOpen: todayMood == null
              ? null
              : () => Navigator.pushNamed(
                  context,
                  AppRoutes.moodDetail,
                  arguments: todayMood.id,
                ),
        ),
        if (todayMood == null && mood.latest != null) ...[
          const SizedBox(height: 10),
          Text(
            'Check-in terakhir: '
            '${mood.latest!.emotions.map((id) => Emotions.byId(id).label).join(' & ')}'
            ' (${AppDateUtils.relativeDay(mood.latest!.updatedAt).toLowerCase()}, '
            '${AppDateUtils.formatTime(mood.latest!.updatedAt)})',
            style: AppText.caption.copyWith(fontSize: 13),
          ),
        ],

        // Ringkasan
        const SectionTitle('Ringkasanmu'),
        SegmentedPills(
          labels: const ['Hari', 'Minggu', 'Bulan'],
          selectedIndex: _period,
          onChanged: (i) => setState(() => _period = i),
        ),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatCard(
                  color: AppColors.primary,
                  textColor: Colors.white,
                  title: 'Check-in',
                  value: '${stats.count}',
                  caption: stats.count == 0
                      ? 'belum ada check-in'
                      : 'tercatat $periodLabel',
                  decoration: const _MiniBars(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  color: AppColors.butter,
                  textColor: AppColors.ink,
                  title: 'Rata-rata intensitas',
                  value: avg == null ? '--' : avg.toStringAsFixed(1),
                  caption: avg == null
                      ? 'Belum ada data'
                      : 'dari skala 5 ($periodLabel)',
                ),
              ),
            ],
          ),
        ),

        if (stats.count == 0) ...[
          const SizedBox(height: 12),
          SoftCard(
            onTap: () => nav.go(1),
            child: Row(
              children: [
                const Icon(Icons.edit_note_rounded, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Belum ada check-in $periodLabel. Ketuk untuk mulai check-in.',
                    style: AppText.bodySoft.copyWith(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Akses cepat
        const SectionTitle('Akses cepat'),
        Row(
          children: [
            Expanded(
              child: _QuickTile(
                icon: Icons.calendar_month_rounded,
                label: 'Riwayat Mood',
                color: AppColors.skyBlue.withAlpha(170),
                onTap: () => Navigator.pushNamed(context, AppRoutes.history),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickTile(
                icon: Icons.book_rounded,
                label: 'Jurnal',
                color: AppColors.peach.withAlpha(190),
                onTap: () => nav.go(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickTile(
                icon: Icons.insights_rounded,
                label: 'Mood Insights',
                color: AppColors.butter.withAlpha(200),
                onTap: () => nav.go(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickTile(
                icon: Icons.spa_rounded,
                label: 'Self-Care',
                color: AppColors.lime.withAlpha(150),
                onTap: () => Navigator.pushNamed(context, AppRoutes.selfCare),
              ),
            ),
          ],
        ),

        // Refleksi harian
        const SectionTitle('Refleksi harian'),
        SoftCard(
          onTap: () => Navigator.pushNamed(context, AppRoutes.reflection),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reflection.todayQuestion.text,
                      style: AppText.title.copyWith(height: 1.3),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      answered
                          ? 'Selesai hari ini: "${reflection.todayReflection!.answer}"'
                          : 'Belum diisi. Ketuk untuk mulai refleksi.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                answered
                    ? Icons.check_circle
                    : Icons.arrow_circle_right_outlined,
                color: AppColors.primary,
                size: 32,
                semanticLabel: answered ? 'Sudah dijawab' : 'Belum dijawab',
              ),
            ],
          ),
        ),

        // Rekomendasi aktivitas berdasarkan check-in terbaru hari ini
        // (diletakkan di bawah Refleksi harian)
        ActivityRecommendationSection(
          entry: todayEntries.isEmpty
              ? null
              : todayEntries.reduce(
                  (a, b) => a.updatedAt.isAfter(b.updatedAt) ? a : b,
                ),
        ),
      ],
    );
  }
}

class _TodayMoodCard extends StatelessWidget {
  const _TodayMoodCard({
    required this.entry,
    required this.onCheckin,
    this.onOpen,
  });

  final MoodEntry? entry;
  final VoidCallback onCheckin;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final emotion = Emotions.byId(e?.emotions.first ?? 'happy');
    final title = e == null
        ? 'Bagaimana perasaanmu hari ini?'
        : e.emotions.map((id) => Emotions.byId(id).label).join(' & ');
    final desc = e == null
        ? 'Check-in singkat membantumu mengenali perasaan hari ini.'
        : (e.note ??
              'Intensitas ${e.intensity}/5, ${intensityLabels[e.intensity - 1].toLowerCase()}.');

    return Material(
      color: AppColors.darkCard,
      borderRadius: BorderRadius.circular(AppDimens.radiusTile + 2),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: e == null ? onCheckin : onOpen,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        e == null
                            ? 'Belum ada mood hari ini'
                            : 'Mood hari ini | ${AppDateUtils.formatTime(e.updatedAt)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: e == null ? 22 : 28,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      desc,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                    if (e == null) ...[
                      const SizedBox(height: 14),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(150, 46),
                        ),
                        onPressed: onCheckin,
                        child: const Text('Check-in sekarang'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              EmotionFace(emotion: emotion, size: 88),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.color,
    required this.textColor,
    required this.title,
    required this.value,
    required this.caption,
    this.decoration,
  });

  final Color color;
  final Color textColor;
  final String title;
  final String value;
  final String caption;
  final Widget? decoration;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 140),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppDimens.radiusTile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ?decoration,
              Text(
                value,
                style: TextStyle(
                  color: textColor,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                style: TextStyle(color: textColor.withAlpha(220), fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniBars extends StatelessWidget {
  const _MiniBars();

  @override
  Widget build(BuildContext context) {
    const heights = [10.0, 18.0, 12.0, 24.0, 16.0, 22.0, 14.0];
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final h in heights)
              Container(
                width: 6,
                height: h,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(200),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: color,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.ink, size: AppDimens.iconMd),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title.copyWith(fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
