import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/emotions.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/date_utils.dart';
import '../../models/journal.dart';
import '../../models/mood_entry.dart';
import '../../core/constants/activity_data.dart';
import '../../viewmodels/activity_viewmodel.dart';
import '../../viewmodels/journal_viewmodel.dart';
import '../../viewmodels/mood_viewmodel.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/emotion_face.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/soft_card.dart';

class JournalEditorScreen extends StatefulWidget {
  const JournalEditorScreen({
    super.key,
    this.journal,
    this.initialTitle,
    this.activityLogId,
    this.initialMoodEntryId,
  });
  final Journal? journal;

  /// Dipakai saat jurnal dibuat dari aktivitas self-care.
  final String? initialTitle;
  final String? activityLogId;
  final String? initialMoodEntryId;

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  bool _link = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(
      text: widget.journal?.title ?? widget.initialTitle ?? '',
    );
    _contentCtrl = TextEditingController(text: widget.journal?.content ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final vm = context.read<JournalViewModel>();
    final mood = context.read<MoodViewModel>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);

    String? error;
    final old = widget.journal;
    if (old == null) {
      String? moodId = widget.initialMoodEntryId;
      if (moodId == null && _link) {
        final today = mood.entriesOn(DateTime.now());
        if (today.isNotEmpty) moodId = today.first.id;
      }
      error = await vm.add(
        title: _titleCtrl.text,
        content: _contentCtrl.text,
        moodEntryId: moodId,
        activityLogId: widget.activityLogId,
      );
    } else {
      error = await vm.update(
        old,
        title: _titleCtrl.text,
        content: _contentCtrl.text,
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    messenger.showSnackBar(const SnackBar(content: Text('Jurnal tersimpan')));
    navigator.pop();
  }

  Future<void> _confirmDelete() async {
    final vm = context.read<JournalViewModel>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showConfirmDialog(
      context,
      title: 'Hapus jurnal ini?',
      message: 'Jurnal akan dihapus dan tidak bisa dikembalikan.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok) return;
    final error = await vm.delete(widget.journal!.id);
    messenger.showSnackBar(SnackBar(content: Text(error ?? 'Jurnal dihapus')));
    if (error == null) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.journal != null;
    final mood = context.watch<MoodViewModel>();
    final canLink = !isEditing && mood.entriesOn(DateTime.now()).isNotEmpty;
    // Mood yang terhubung dengan jurnal ini (jika ada dan masih tersimpan).
    final linkedId = widget.journal?.moodEntryId;
    final MoodEntry? linkedMood = linkedId == null ? null : mood.byId(linkedId);
    // Aktivitas yang terhubung dengan jurnal ini (jika ada).
    final activityLogId = widget.journal?.activityLogId ?? widget.activityLogId;
    final actLog = activityLogId == null
        ? null
        : context.watch<ActivityViewModel>().logById(activityLogId);
    final linkedActivity = actLog == null
        ? null
        : ActivityData.byId(actLog.activityId);

    return AppScaffold(
      title: isEditing ? 'Ubah jurnal' : 'Jurnal baru',
      actions: [
        if (isEditing)
          IconButton(
            tooltip: 'Hapus jurnal',
            onPressed: _confirmDelete,
            icon: const Icon(Icons.delete_outline),
          ),
      ],
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12, left: 4),
                child: Text(
                  isEditing
                      ? 'Ditulis ${AppDateUtils.formatDateTime(widget.journal!.createdAt)}'
                      : AppDateUtils.formatFull(DateTime.now()),
                  style: AppText.caption,
                ),
              ),
              if (linkedActivity != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: linkedActivity.color,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.spa_outlined,
                        color: AppColors.primaryDark,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Terkait aktivitas: ${linkedActivity.title}',
                          style: AppText.title.copyWith(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (linkedMood != null) ...[
                _LinkedMoodCard(
                  entry: linkedMood,
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.moodDetail,
                    arguments: linkedMood.id,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _titleCtrl,
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                style: AppText.title.copyWith(fontSize: 18),
                decoration: const InputDecoration(hintText: 'Judul'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Judul wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _contentCtrl,
                minLines: 10,
                maxLines: null,
                maxLength: 10000,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                style: AppText.body.copyWith(fontSize: 16, height: 1.55),
                decoration: const InputDecoration(
                  hintText: 'Tulis apa yang ada di pikiranmu...',
                  alignLabelWithHint: true,
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Isi jurnal wajib diisi.'
                    : null,
              ),
              if (canLink)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hubungkan dengan check-in hari ini'),
                  value: _link,
                  onChanged: (v) => setState(() => _link = v),
                ),
              const SizedBox(height: 16),
              LoadingButton(
                label: 'Simpan jurnal',
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ringkasan mood yang terhubung dengan jurnal (ketuk untuk melihat detail check-in).
class _LinkedMoodCard extends StatelessWidget {
  const _LinkedMoodCard({required this.entry, required this.onTap});
  final MoodEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final first = Emotions.byId(entry.emotions.first);
    final names = entry.emotions
        .map((id) => Emotions.byId(id).label)
        .join(' & ');
    return SoftCard(
      color: first.cardColor,
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          EmotionFace(emotion: first, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mood terkait: $names',
                  style: AppText.title.copyWith(fontSize: 14),
                ),
                Text(
                  'Intensitas ${entry.intensity}/5 | '
                  '${AppDateUtils.formatDateTime(entry.createdAt)}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.inkSoft),
        ],
      ),
    );
  }
}
