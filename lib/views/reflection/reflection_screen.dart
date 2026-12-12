import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../viewmodels/reflection_viewmodel.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/soft_card.dart';
import 'reflection_history_screen.dart';

class ReflectionScreen extends StatefulWidget {
  const ReflectionScreen({super.key});

  @override
  State<ReflectionScreen> createState() => _ReflectionScreenState();
}

class _ReflectionScreenState extends State<ReflectionScreen> {
  final _ctrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = context.read<ReflectionViewModel>().todayReflection;
    if (existing != null) _ctrl.text = existing.answer;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _openHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ReflectionHistoryScreen()),
    );
  }

  Future<void> _save() async {
    final vm = context.read<ReflectionViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final error = await vm.saveToday(_ctrl.text);
    if (!mounted) return;
    setState(() => _saving = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          error ?? 'Refleksi tersimpan. Terima kasih sudah meluangkan waktu.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReflectionViewModel>();
    final answered = vm.todayReflection != null;

    return AppScaffold(
      title: 'Refleksi Harian',
      actions: [
        IconButton(
          tooltip: 'Riwayat refleksi',
          icon: const Icon(Icons.history),
          onPressed: _openHistory,
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          SoftCard(
            color: AppColors.butter,
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.wb_twilight_rounded,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(height: 10),
                Text(
                  vm.todayQuestion.text,
                  style: AppText.h1.copyWith(fontSize: 22, height: 1.25),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Text(
              'Tidak ada jawaban yang benar atau salah. Tulis seperti yang kamu rasakan.',
              style: AppText.caption,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _ctrl,
            minLines: 6,
            maxLines: 10,
            maxLength: 2000,
            textCapitalization: TextCapitalization.sentences,
            style: AppText.body.copyWith(fontSize: 15, height: 1.5),
            decoration: const InputDecoration(
              hintText: 'Tulis jawabanmu di sini...',
            ),
          ),
          const SizedBox(height: 12),
          LoadingButton(
            label: answered ? 'Perbarui refleksi' : 'Simpan refleksi',
            loading: _saving,
            onPressed: _save,
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _openHistory,
            child: const Text('Lihat refleksi sebelumnya'),
          ),
        ],
      ),
    );
  }
}
