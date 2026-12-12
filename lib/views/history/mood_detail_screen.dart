import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/emotions.dart';
import '../../core/constants/triggers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../viewmodels/journal_viewmodel.dart';
import '../../viewmodels/mood_viewmodel.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/emotion_face.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_title.dart';
import '../../widgets/soft_card.dart';
import '../journal/journal_editor_screen.dart';
import '../mood/checkin_screen.dart';

class MoodDetailScreen extends StatelessWidget {
  const MoodDetailScreen({super.key, required this.entryId});
  final String entryId;

  Future<void> _confirmDelete(BuildContext context) async {
    final vm = context.read<MoodViewModel>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showConfirmDialog(
      context,
      title: 'Hapus check-in ini?',
      message: 'Check-in yang dihapus tidak bisa dikembalikan.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok) return;
    final error = await vm.deleteEntry(entryId);
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Check-in dihapus')),
    );
    if (error == null) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodViewModel>();
    final journals = context.watch<JournalViewModel>();
    final entry = mood.byId(entryId);

    if (entry == null) {
      return const AppScaffold(
        title: 'Check-in',
        body: EmptyState(
          icon: Icons.search_off,
          title: 'Check-in tidak ditemukan',
          message: 'Check-in ini mungkin sudah dihapus.',
        ),
      );
    }

    final first = Emotions.byId(entry.emotions.first);
    final linked = journals.forMood(entry.id);

    return AppScaffold(
      title: 'Detail check-in',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Center(child: EmotionFace(emotion: first, size: 110)),
          const SizedBox(height: 14),
          Text(
            entry.emotions.map((id) => Emotions.byId(id).label).join(' & '),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Check-in ${entry.isDaily ? 'harian' : 'cepat'}  |  ${AppDateUtils.formatDateTime(entry.createdAt)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
          ),
          const SectionTitle('Intensitas'),
          SoftCard(
            child: Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  Container(
                    width: 22,
                    height: 22,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: i <= entry.intensity
                          ? AppColors.primary
                          : AppColors.primary.withAlpha(40),
                      shape: BoxShape.circle,
                    ),
                  ),
                const Spacer(),
                Text(
                  '${entry.intensity}/5  ${intensityLabels[entry.intensity - 1]}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          const SectionTitle('Perasaan'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final id in entry.emotions)
                Chip(
                  backgroundColor: Emotions.byId(id).cardColor,
                  label: Text(Emotions.byId(id).label),
                ),
            ],
          ),
          const SectionTitle('Hal yang terkait'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final id in entry.triggers)
                Chip(
                  avatar: Icon(Triggers.byId(id).icon, size: 18),
                  label: Text(Triggers.byId(id).label),
                ),
            ],
          ),
          if (entry.note != null) ...[
            const SectionTitle('Catatan'),
            SoftCard(
              child: Text(entry.note!, style: const TextStyle(height: 1.4)),
            ),
          ],
          if (linked.isNotEmpty) ...[
            const SectionTitle('Jurnal terkait'),
            for (final j in linked)
              SoftCard(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => JournalEditorScreen(journal: j),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.book_outlined, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        j.title,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.inkSoft),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CheckinScreen(editing: entry)),
            ),
            child: const Text('Ubah check-in'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => _confirmDelete(context),
            child: const Text('Hapus check-in'),
          ),
        ],
      ),
    );
  }
}
