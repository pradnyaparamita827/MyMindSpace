import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_text.dart';
import '../../viewmodels/mood_viewmodel.dart';
import '../../viewmodels/nav_viewmodel.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/mood_feedback_widget.dart';
import '../activity/activity_detail_screen.dart';

/// Halaman feedback emosional yang tampil setelah check-in disimpan.
class MoodFeedbackScreen extends StatelessWidget {
  const MoodFeedbackScreen({super.key, required this.entryId});
  final String entryId;

  void _goHome(BuildContext context) {
    final nav = context.read<NavViewModel>();
    Navigator.of(context).popUntil((r) => r.isFirst);
    nav.go(0);
  }

  @override
  Widget build(BuildContext context) {
    final entry = context.watch<MoodViewModel>().byId(entryId);
    if (entry == null) {
      return AppScaffold(
        title: 'Feedback Check-in',
        body: EmptyState(
          icon: Icons.search_off_rounded,
          title: 'Check-in tidak ditemukan',
          message: 'Check-in ini mungkin sudah dihapus.',
          actionLabel: 'Ke Dashboard',
          onAction: () => _goHome(context),
        ),
      );
    }

    return AppScaffold(
      title: 'Feedback Check-in',
      body: ListView(
        padding: AppDimens.pageTight,
        children: [
          MoodFeedbackWidget(
            entry: entry,
            onOpenActivity: (rec) => Navigator.pushNamed(
              context,
              AppRoutes.activityDetail,
              arguments: ActivityDetailArgs(
                rec.activity.id,
                moodEntryId: entry.id,
                reason: rec.reason,
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.selfCare),
            child: const Text('Lihat rekomendasi lainnya'),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () => _goHome(context),
            child: const Text('Ke Dashboard'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Ini pendamping untuk mengenali perasaan, bukan diagnosis dan bukan pengganti '
            'bantuan profesional.',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}
