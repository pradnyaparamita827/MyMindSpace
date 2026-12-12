import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/session_helper.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/soft_card.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  Future<void> _confirmDelete(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final session = SessionHelper.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (ok != true) return;

    // Hapus akun dulu; jika berhasil, hapus seluruh data milik akun itu.
    final deleted = await auth.deleteAccount();
    if (!deleted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(auth.error ?? 'Akun gagal dihapus. Silakan coba lagi.'),
        ),
      );
      return;
    }
    await session.resetAll();
    navigator.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    const points = [
      (
        Icons.lock_outline,
        'Catatanmu bersifat pribadi',
        'Check-in, jurnal, dan refleksi hanya ditampilkan di dalam akunmu.',
      ),
      (
        Icons.notifications_off_outlined,
        'Notifikasi tidak menampilkan isi catatan',
        'Pengingat tidak pernah menampilkan isi catatan atau jurnalmu.',
      ),
      (
        Icons.health_and_safety_outlined,
        'Bukan alat medis',
        'myMindSpace membantumu berefleksi. Aplikasi ini tidak mendiagnosis atau mengobati apa pun.',
      ),
    ];

    return AppScaffold(
      title: 'Privasi dan data',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const InfoBanner(
            title: 'Status penyimpanan saat ini',
            message:
                'Check-in, jurnal, refleksi, pengingat, dan aktivitasmu disimpan di server '
                'myMindSpace (database PostgreSQL), terpisah untuk setiap akun. '
                'Menghapus akun akan menghapus seluruh datanya secara permanen. '
                'Aplikasi membutuhkan koneksi ke server untuk menyimpan dan memuat data.',
            kind: BannerKind.info,
          ),
          const SizedBox(height: 16),
          for (final p in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SoftCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(p.$1, color: AppColors.primary),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.$2, style: AppText.title),
                          const SizedBox(height: 2),
                          Text(
                            p.$3,
                            style: AppText.body.copyWith(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error, width: 1.2),
            ),
            onPressed: () => _confirmDelete(context),
            child: const Text('Hapus akun dan data'),
          ),
        ],
      ),
    );
  }
}

/// Dialog konfirmasi hapus akun. Controller dikelola oleh State dialog sendiri
/// sehingga aman di-dispose setelah animasi penutupan selesai.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Hapus akun?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Akun beserta seluruh check-in, jurnal, dan refleksimu akan dihapus '
            'permanen. Ketik HAPUS untuk mengonfirmasi.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'HAPUS'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _ctrl.text.trim().toUpperCase() == 'HAPUS'
              ? () => Navigator.pop(context, true)
              : null,
          child: const Text('Hapus', style: TextStyle(color: AppColors.error)),
        ),
      ],
    );
  }
}
