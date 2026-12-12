import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/activity_data.dart';
import '../../core/constants/emotions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/date_utils.dart';
import '../../models/activity.dart';
import '../../viewmodels/activity_viewmodel.dart';
import '../../viewmodels/mood_viewmodel.dart';
import '../../widgets/activity_card.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/emotion_face.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/section_title.dart';
import '../../widgets/soft_card.dart';
import '../journal/journal_editor_screen.dart';

/// Argumen halaman detail aktivitas.
class ActivityDetailArgs {
  const ActivityDetailArgs(this.activityId, {this.moodEntryId, this.reason});

  final String activityId;

  /// Check-in yang menjadi konteks rekomendasi (boleh kosong).
  final String? moodEntryId;

  /// Alasan rekomendasi untuk pengguna ini (boleh kosong).
  final String? reason;
}

class ActivityDetailScreen extends StatefulWidget {
  const ActivityDetailScreen({super.key, required this.args});
  final ActivityDetailArgs args;

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  bool _busy = false; // cegah ketukan ganda saat menyimpan

  void _toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _start() async {
    if (_busy) return;
    setState(() => _busy = true);
    final error = await context.read<ActivityViewModel>().start(
      widget.args.activityId,
      widget.args.moodEntryId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    _toast(
      error ?? 'Aktivitas dimulai. Lakukan dengan santai, kamu boleh berhenti kapan saja.',
    );
  }

  Future<void> _complete() async {
    if (_busy) return;
    final acts = context.read<ActivityViewModel>();
    setState(() => _busy = true);
    final error = await acts.complete(
      widget.args.activityId,
      widget.args.moodEntryId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      _toast(error);
      return;
    }
    _toast('Kerja bagus sudah meluangkan waktu untuk dirimu.');
    final log = acts.logFor(widget.args.activityId, widget.args.moodEntryId);
    if (log == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _AfterFeelingSheet(logId: log.id),
    );
  }

  Future<void> _toggleSaved() async {
    final acts = context.read<ActivityViewModel>();
    final wasSaved = acts.isSaved(widget.args.activityId);
    final error = await acts.toggleSaved(widget.args.activityId);
    if (!mounted) return;
    _toast(
      error ??
          (wasSaved
              ? 'Aktivitas dihapus dari tersimpan.'
              : 'Aktivitas disimpan.'),
    );
  }

  void _writeJournal(Activity activity, ActivityLog log) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JournalEditorScreen(
          initialTitle: 'Setelah ${activity.title}',
          activityLogId: log.id,
          initialMoodEntryId: widget.args.moodEntryId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activity = ActivityData.byId(widget.args.activityId);
    if (activity == null) {
      return const AppScaffold(
        title: 'Detail Aktivitas',
        body: EmptyState(
          icon: Icons.search_off_rounded,
          title: 'Aktivitas tidak ditemukan',
          message: 'Aktivitas ini sudah tidak tersedia.',
        ),
      );
    }

    final acts = context.watch<ActivityViewModel>();
    final mood = context.watch<MoodViewModel>();
    final moodId = widget.args.moodEntryId;
    final entry = moodId == null ? null : mood.byId(moodId);
    final log = acts.logFor(activity.id, moodId);
    final status = log?.status ?? ActivityStatus.notTried;
    final saved = acts.isSaved(activity.id);
    final category = ActivityData.categoryById(activity.categoryId);

    var reason = widget.args.reason ?? activity.reasonDefault;
    if (entry != null) {
      final names = entry.emotions
          .map((id) => Emotions.byId(id).label)
          .join(' & ');
      reason =
          'Berdasarkan check-in-mu ($names, intensitas ${entry.intensity}/5): $reason';
    }

    return AppScaffold(
      title: 'Detail Aktivitas',
      body: ListView(
        padding: AppDimens.pageTight,
        children: [
          Container(
            height: 230,
            decoration: BoxDecoration(
              color: activity.color,
              borderRadius: BorderRadius.circular(AppDimens.radiusTile + 6),
            ),
            child: Center(
              child: ActivityIllustration(activity: activity, size: 210),
            ),
          ),
          const SizedBox(height: 16),
          Text(activity.title, style: AppText.h1.copyWith(fontSize: 24)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoChip(
                icon: Icons.timer_outlined,
                text: '${activity.minutes} menit',
              ),
              _InfoChip(icon: category.icon, text: category.label),
              _InfoChip(
                icon: Icons.bolt_outlined,
                text: 'Tingkat: ${activity.energy.label}',
              ),
              _InfoChip(
                icon: status == ActivityStatus.done
                    ? Icons.check_circle_outline
                    : Icons.radio_button_unchecked,
                text: status.label,
                highlight: status != ActivityStatus.notTried,
              ),
            ],
          ),
          if (status == ActivityStatus.inProgress &&
              log?.startedAt != null) ...[
            const SizedBox(height: 12),
            InfoBanner(
              message:
                  'Sedang dilakukan sejak ${AppDateUtils.formatTime(log!.startedAt!)}. '
                  'Tandai selesai kalau sudah, atau berhenti kapan pun kamu mau.',
              kind: BannerKind.info,
            ),
          ],
          if (status == ActivityStatus.done && log?.completedAt != null) ...[
            const SizedBox(height: 12),
            InfoBanner(
              message:
                  'Selesai pada ${AppDateUtils.formatDateTime(log!.completedAt!)}. '
                  'Terima kasih sudah meluangkan waktu untukmu.',
              kind: BannerKind.success,
            ),
            if (log.afterFeeling != null) ...[
              const SizedBox(height: 8),
              Text(
                'Perasaanmu setelahnya (catatanmu sendiri): '
                '${Emotions.byId(log.afterFeeling!).label}',
                style: AppText.caption.copyWith(fontSize: 13),
              ),
            ],
          ],
          const SectionTitle('Mengapa aktivitas ini direkomendasikan?'),
          SoftCard(
            child: Text(reason, style: AppText.body.copyWith(height: 1.5)),
          ),
          const SectionTitle('Cara melakukan aktivitas'),
          SoftCard(
            child: Column(
              children: [
                for (var i = 0; i < activity.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            activity.steps[i],
                            style: AppText.body.copyWith(height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SectionTitle('Manfaat aktivitas'),
          SoftCard(
            child: Column(
              children: [
                for (final b in activity.benefits)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 20,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            b,
                            style: AppText.body.copyWith(height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Tombol aksi
          if (status == ActivityStatus.inProgress)
            LoadingButton(
              label: 'Tandai Selesai',
              icon: Icons.check_rounded,
              loading: _busy,
              onPressed: _complete,
            )
          else
            LoadingButton(
              label: status == ActivityStatus.done
                  ? 'Mulai Lagi'
                  : 'Mulai Aktivitas',
              icon: Icons.play_arrow_rounded,
              loading: _busy,
              onPressed: _start,
            ),
          const SizedBox(height: 10),
          if (status != ActivityStatus.inProgress &&
              status != ActivityStatus.done)
            OutlinedButton.icon(
              onPressed: _busy ? null : _complete,
              icon: const Icon(Icons.check_rounded),
              label: const Text('Tandai Selesai'),
            ),
          if (status == ActivityStatus.done && log != null) ...[
            OutlinedButton.icon(
              onPressed: () => _writeJournal(activity, log),
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Tulis jurnal tentang aktivitas ini'),
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _toggleSaved,
            icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
            label: Text(saved ? 'Tersimpan' : 'Simpan Aktivitas'),
          ),
          const SizedBox(height: 20),
          const Text(
            'Ini hanya ide umum untuk membantu merawat diri. Tidak ada jaminan hasil tertentu, '
            'dan bukan pengganti bantuan profesional. Jika terasa terlalu berat, '
            'pertimbangkan bercerita kepada orang yang kamu percaya atau tenaga profesional.',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.text,
    this.highlight = false,
  });
  final IconData icon;
  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlight ? AppColors.primarySoft : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primaryDark),
          const SizedBox(width: 5),
          Text(
            text,
            style: AppText.caption.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pertanyaan opsional setelah aktivitas selesai. Hanya mencatat apa yang
/// dipilih pengguna; tidak menyimpulkan bahwa mood membaik.
class _AfterFeelingSheet extends StatefulWidget {
  const _AfterFeelingSheet({required this.logId});
  final String logId;

  @override
  State<_AfterFeelingSheet> createState() => _AfterFeelingSheetState();
}

class _AfterFeelingSheetState extends State<_AfterFeelingSheet> {
  final _noteCtrl = TextEditingController();
  String? _feeling;
  bool _saving = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final acts = context.read<ActivityViewModel>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final error = await acts.saveAfterFeeling(
      widget.logId,
      feeling: _feeling,
      note: _noteCtrl.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Terima kasih sudah berbagi. Catatan ini hanya milikmu.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canSave = _feeling != null || _noteCtrl.text.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bagaimana perasaanmu setelah melakukan aktivitas ini?',
              style: AppText.h2,
            ),
            const SizedBox(height: 4),
            const Text(
              'Opsional. Kamu boleh melewatinya.',
              style: AppText.caption,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in Emotions.all)
                  ChoiceChip(
                    avatar: EmotionFace(emotion: e, size: 22),
                    label: Text(e.label),
                    selected: _feeling == e.id,
                    onSelected: (s) =>
                        setState(() => _feeling = s ? e.id : null),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _noteCtrl,
              maxLines: 2,
              maxLength: 200,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Catatan singkat (opsional)',
              ),
            ),
            const SizedBox(height: 8),
            LoadingButton(
              label: 'Simpan',
              loading: _saving,
              onPressed: canSave ? _save : null,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Lewati'),
            ),
          ],
        ),
      ),
    );
  }
}
