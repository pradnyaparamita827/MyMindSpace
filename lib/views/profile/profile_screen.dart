import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_text.dart';
import '../../repositories/auth_repository.dart';
import '../../services/export_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/journal_viewmodel.dart';
import '../../viewmodels/mood_viewmodel.dart';
import '../../viewmodels/reflection_viewmodel.dart';
import '../../viewmodels/nav_viewmodel.dart';
import '../../viewmodels/reminder_viewmodel.dart';
import '../../viewmodels/session_helper.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/page_header.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final nav = context.read<NavViewModel>();
    final session = SessionHelper.of(context);
    final ok = await showConfirmDialog(
      context,
      title: 'Keluar dari akun?',
      message: 'Kamu bisa masuk kembali kapan saja.',
      confirmLabel: 'Keluar',
    );
    if (!ok) return;
    nav.go(0);
    await auth.logout();
    await session.endSession();
  }

  /// Menyalin data MILIK AKUN YANG SEDANG LOGIN (mood, jurnal, refleksi) sebagai JSON.
  Future<void> _export(BuildContext context) async {
    final user = context.read<AuthViewModel>().user;
    if (user == null) return;
    final json = ExportService.buildJson(
      name: user.name,
      email: user.email,
      moods: context.read<MoodViewModel>().entries,
      journals: context.read<JournalViewModel>().items,
      reflections: context.read<ReflectionViewModel>().items,
    );
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Clipboard.setData(ClipboardData(text: json));
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Data disalin ke clipboard (format JSON). Tempel di aplikasi catatan untuk menyimpannya.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Data gagal disalin. Silakan coba lagi.')),
      );
    }
  }

  void _about(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.appName),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.tagline, style: AppText.title),
            SizedBox(height: 8),
            Text('Versi ${AppStrings.version}', style: AppText.caption),
            SizedBox(height: 12),
            Text(
              'myMindSpace membantumu mencatat dan merefleksikan perasaan. '
              'Aplikasi ini bukan alat diagnosis, bukan terapi, dan bukan pengganti bantuan profesional.',
              style: AppText.body,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    final reminderVm = context.watch<ReminderViewModel>();
    final reminder = reminderVm.reminder;
    final name = user?.name ?? '';
    final isDemo = user?.email == AuthRepository.demoEmail;

    String reminderSubtitle;
    if (!reminder.isEnabled) {
      reminderSubtitle = 'Nonaktif';
    } else if (reminderVm.isScheduled) {
      reminderSubtitle = 'Setiap hari pukul ${reminder.timeString}';
    } else {
      reminderSubtitle =
          'Tersimpan ${reminder.timeString} (notifikasi belum aktif)';
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const PageHeader(bold: 'Profil'),
        const SizedBox(height: AppDimens.headerGap),
        Center(
          child: CircleAvatar(
            radius: 46,
            backgroundColor: AppColors.primary,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(
                fontSize: 38,
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          name,
          textAlign: TextAlign.center,
          style: AppText.h1.copyWith(fontSize: 24),
        ),
        Text(
          user?.email ?? '',
          textAlign: TextAlign.center,
          style: AppText.bodySoft,
        ),
        if (isDemo) ...[
          const SizedBox(height: 16),
          const InfoBanner(
            title: 'Akun demo',
            message: 'Data di akun ini adalah contoh untuk melihat fitur aplikasi, bukan catatan asli.',
            kind: BannerKind.warning,
          ),
        ],
        const SizedBox(height: 24),
        _MenuTile(
          icon: Icons.person_outline,
          title: 'Ubah profil',
          onTap: () => Navigator.pushNamed(context, AppRoutes.editProfile),
        ),
        _MenuTile(
          icon: Icons.notifications_none_rounded,
          title: 'Pengingat',
          subtitle: reminderSubtitle,
          onTap: () => Navigator.pushNamed(context, AppRoutes.reminder),
        ),
        _MenuTile(
          icon: Icons.lock_outline,
          title: 'Privasi dan data',
          onTap: () => Navigator.pushNamed(context, AppRoutes.privacy),
        ),
        _MenuTile(
          icon: Icons.ios_share_rounded,
          title: 'Ekspor data saya',
          subtitle: 'Salin mood, jurnal, dan refleksi (JSON)',
          onTap: () => _export(context),
        ),
        _MenuTile(
          icon: Icons.slideshow_rounded,
          title: 'Lihat pengantar aplikasi',
          onTap: () => Navigator.pushNamed(context, AppRoutes.onboarding),
        ),
        _MenuTile(
          icon: Icons.info_outline,
          title: 'Tentang aplikasi',
          subtitle: 'Versi ${AppStrings.version}',
          onTap: () => _about(context),
        ),
        _MenuTile(
          icon: Icons.logout,
          title: 'Keluar',
          onTap: () => _logout(context),
        ),
        const SizedBox(height: 24),
        const Text(
          'myMindSpace adalah alat bantu mengenali dan merefleksikan perasaan. '
          'Aplikasi ini bukan diagnosis, bukan terapi, dan bukan pengganti bantuan profesional.',
          textAlign: TextAlign.center,
          style: AppText.caption,
        ),
      ],
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SoftCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.title),
                  if (subtitle != null) Text(subtitle!, style: AppText.caption),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.inkSoft),
          ],
        ),
      ),
    );
  }
}
