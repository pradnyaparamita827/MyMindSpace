import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_text.dart';
import '../../core/utils/date_utils.dart';
import '../../models/reflection.dart';
import '../../viewmodels/reflection_viewmodel.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/soft_card.dart';

class ReflectionHistoryScreen extends StatelessWidget {
  const ReflectionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReflectionViewModel>();

    Widget body;
    if (vm.loading) {
      body = const LoadingView();
    } else if (vm.error != null) {
      body = ErrorState(message: vm.error!, onRetry: vm.load);
    } else if (vm.items.isEmpty) {
      body = EmptyState(
        icon: Icons.chat_bubble_outline,
        title: 'Belum ada refleksi',
        message: 'Jawabanmu untuk pertanyaan harian akan muncul di sini.',
        actionLabel: 'Mulai refleksi',
        onAction: () => Navigator.pop(context),
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        itemCount: vm.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final r = vm.items[i];
          return SoftCard(
            onTap: () => _showEditor(context, r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.question, style: AppText.title.copyWith(height: 1.3)),
                const SizedBox(height: 6),
                Text(
                  r.answer,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body,
                ),
                const SizedBox(height: 8),
                Text(
                  AppDateUtils.formatDateTime(r.createdAt),
                  style: AppText.caption,
                ),
              ],
            ),
          );
        },
      );
    }

    return AppScaffold(title: 'Riwayat refleksi', body: body);
  }

  void _showEditor(BuildContext context, Reflection r) {
    final vm = context.read<ReflectionViewModel>();
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _ReflectionEditSheet(
        reflection: r,
        onSave: (answer) async {
          final error = await vm.updateAnswer(r, answer);
          if (error != null) {
            messenger.showSnackBar(SnackBar(content: Text(error)));
            return;
          }
          if (ctx.mounted) Navigator.pop(ctx);
          messenger.showSnackBar(
            const SnackBar(content: Text('Refleksi diperbarui')),
          );
        },
        onDelete: () async {
          final ok = await showConfirmDialog(
            ctx,
            title: 'Hapus refleksi ini?',
            message: 'Refleksi yang dihapus tidak bisa dikembalikan.',
            confirmLabel: 'Hapus',
            destructive: true,
          );
          if (!ok) return;
          final error = await vm.delete(r.id);
          if (error == null && ctx.mounted) Navigator.pop(ctx);
          messenger.showSnackBar(
            SnackBar(content: Text(error ?? 'Refleksi dihapus')),
          );
        },
      ),
    );
  }
}

/// Lembar edit dengan controller milik State sendiri (aman di-dispose).
class _ReflectionEditSheet extends StatefulWidget {
  const _ReflectionEditSheet({
    required this.reflection,
    required this.onSave,
    required this.onDelete,
  });

  final Reflection reflection;
  final Future<void> Function(String answer) onSave;
  final Future<void> Function() onDelete;

  @override
  State<_ReflectionEditSheet> createState() => _ReflectionEditSheetState();
}

class _ReflectionEditSheetState extends State<_ReflectionEditSheet> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.reflection.answer);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.reflection.question, style: AppText.h2),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              minLines: 4,
              maxLines: 8,
              maxLength: 2000,
              decoration: const InputDecoration(hintText: 'Jawabanmu'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => widget.onSave(_ctrl.text),
              child: const Text('Simpan perubahan'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: widget.onDelete,
              child: const Text('Hapus refleksi'),
            ),
          ],
        ),
      ),
    );
  }
}
