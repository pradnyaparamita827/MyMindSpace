import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/date_utils.dart';
import '../../models/journal.dart';
import '../../viewmodels/journal_viewmodel.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/id_pickers.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_header.dart';
import '../../widgets/soft_card.dart';
import 'journal_editor_screen.dart';

class JournalListScreen extends StatefulWidget {
  const JournalListScreen({super.key});

  @override
  State<JournalListScreen> createState() => _JournalListScreenState();
}

class _JournalListScreenState extends State<JournalListScreen> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(
      text: context.read<JournalViewModel>().query,
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openEditor([Journal? journal]) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => JournalEditorScreen(journal: journal)),
    );
  }

  Future<void> _pickDate() async {
    final vm = context.read<JournalViewModel>();
    final picked = await showIdDatePicker(
      context,
      initialDate: vm.filterDate,
      title: 'Pilih tanggal jurnal',
    );
    if (picked != null) vm.setFilterDate(picked);
  }

  Future<void> _delete(Journal j) async {
    final vm = context.read<JournalViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showConfirmDialog(
      context,
      title: 'Hapus jurnal ini?',
      message: 'Jurnal "${j.title}" akan dihapus dan tidak bisa dikembalikan.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok) return;
    final error = await vm.delete(j.id);
    messenger.showSnackBar(SnackBar(content: Text(error ?? 'Jurnal dihapus')));
  }

  /// Mengelompokkan jurnal per tanggal (urutan terbaru lebih dulu).
  Map<String, List<Journal>> _group(List<Journal> list) {
    final groups = <String, List<Journal>>{};
    for (final j in list) {
      groups.putIfAbsent(AppDateUtils.dateKey(j.createdAt), () => []).add(j);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<JournalViewModel>();
    final filtered = vm.filtered;

    Widget body;
    if (vm.loading) {
      body = const LoadingView();
    } else if (vm.error != null) {
      body = ErrorState(message: vm.error!, onRetry: vm.load);
    } else if (vm.items.isEmpty) {
      body = EmptyState(
        icon: Icons.edit_note_rounded,
        title: 'Jurnalmu masih kosong',
        message: 'Tulis tentang harimu, pikiranmu, atau perasaanmu. Hanya kamu yang bisa membacanya.',
        actionLabel: 'Tulis jurnal pertama',
        onAction: _openEditor,
      );
    } else if (filtered.isEmpty) {
      body = EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Jurnal tidak ditemukan',
        message: 'Tidak ada jurnal yang cocok dengan pencarian atau tanggal yang dipilih.',
        actionLabel: 'Hapus filter',
        onAction: () {
          _searchCtrl.clear();
          vm.clearFilters();
        },
      );
    } else {
      final groups = _group(filtered);
      body = ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
        children: [
          for (final key in groups.keys) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 0, 8),
              child: Text(
                AppDateUtils.relativeDay(groups[key]!.first.createdAt),
                style: AppText.caption.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            for (final j in groups[key]!)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _JournalCard(
                  journal: j,
                  onTap: () => _openEditor(j),
                  onDelete: () => _delete(j),
                ),
              ),
          ],
        ],
      );
    }

    final showTools = !vm.loading && vm.error == null && vm.items.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: vm.items.isEmpty
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: _openEditor,
              icon: const Icon(Icons.edit),
              label: const Text('Tulis'),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, AppDimens.headerGap),
            child: PageHeader(light: 'Jurnal', bold: 'pribadimu'),
          ),
          if (showTools)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onChanged: vm.setQuery,
                    decoration: InputDecoration(
                      hintText: 'Cari judul atau isi jurnal',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: vm.query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Hapus pencarian',
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _searchCtrl.clear();
                                vm.setQuery('');
                              },
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.event, size: 18),
                        label: Text(
                          vm.filterDate == null
                              ? 'Semua tanggal'
                              : AppDateUtils.formatFull(vm.filterDate!),
                        ),
                        onPressed: _pickDate,
                      ),
                      if (vm.filterDate != null)
                        ActionChip(
                          avatar: const Icon(Icons.close, size: 18),
                          label: const Text('Hapus tanggal'),
                          onPressed: () => vm.setFilterDate(null),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _JournalCard extends StatelessWidget {
  const _JournalCard({
    required this.journal,
    required this.onTap,
    required this.onDelete,
  });

  final Journal journal;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  journal.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title.copyWith(fontSize: 17),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opsi jurnal',
                icon: const Icon(Icons.more_vert, color: AppColors.inkSoft),
                onSelected: (v) {
                  if (v == 'edit') onTap();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Buka dan ubah')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Text(
              journal.content,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.body,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.schedule,
                    size: 14,
                    color: AppColors.inkSoft,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    AppDateUtils.formatTime(journal.createdAt),
                    style: AppText.caption,
                  ),
                ],
              ),
              if (journal.activityLogId != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.spa_outlined,
                      size: 14,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      'Terkait aktivitas',
                      style: AppText.caption.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              if (journal.moodEntryId != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.link,
                      size: 14,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      'Terhubung dengan check-in',
                      style: AppText.caption.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
