import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../viewmodels/reminder_viewmodel.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/id_pickers.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/soft_card.dart';

class ReminderSettingsScreen extends StatelessWidget {
  const ReminderSettingsScreen({super.key});

  Future<void> _toggle(BuildContext context, bool value) async {
    final vm = context.read<ReminderViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final problem = await vm.setEnabled(value);
    final String text;
    if (problem != null) {
      text = problem;
    } else if (!value) {
      text = 'Pengingat dimatikan dan jadwal notifikasi dibatalkan';
    } else if (vm.isScheduled) {
      text = 'Pengingat harian dijadwalkan pukul ${vm.reminder.timeString}';
    } else {
      text =
          'Pengaturan disimpan. Notifikasi belum dijadwalkan di perangkat ini.';
    }
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickTime(BuildContext context) async {
    final vm = context.read<ReminderViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final r = vm.reminder;
    final picked = await showIdTimePicker(
      context,
      initialTime: TimeOfDay(hour: r.hour, minute: r.minute),
      title: 'Pilih waktu pengingat',
    );
    if (picked != null) {
      final problem = await vm.setTime(picked.hour, picked.minute);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            problem ??
                (vm.isScheduled
                    ? 'Jadwal diperbarui ke ${vm.reminder.timeString}'
                    : 'Waktu pengingat disimpan'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReminderViewModel>();
    final r = vm.reminder;

    return AppScaffold(
      title: 'Pengingat',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const Text(
            'Dapatkan pengingat lembut untuk check-in. Kamu bisa mematikannya kapan saja.',
            style: AppText.bodySoft,
          ),
          const SizedBox(height: 16),
          if (!vm.notificationsAvailable) ...[
            const InfoBanner(
              title: 'Notifikasi belum aktif',
              message:
                  'Notifikasi pengingat hanya berjalan di aplikasi Android. Di perangkat ini '
                  '(mis. browser) pengaturan hanya tersimpan dan belum dikirim sebagai notifikasi.',
              kind: BannerKind.warning,
            ),
            const SizedBox(height: 16),
          ],
          SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: SwitchListTile(
              title: const Text('Pengingat harian', style: AppText.title),
              value: r.isEnabled,
              onChanged: (v) => _toggle(context, v),
            ),
          ),
          const SizedBox(height: 12),
          SoftCard(
            onTap: r.isEnabled ? () => _pickTime(context) : null,
            child: Row(
              children: [
                Icon(
                  Icons.schedule,
                  color: r.isEnabled ? AppColors.primary : AppColors.inkSoft,
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text('Waktu pengingat', style: AppText.title),
                ),
                Text(
                  r.timeString,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: r.isEnabled ? AppColors.ink : AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          if (!r.isEnabled) ...[
            const SizedBox(height: 6),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                'Aktifkan pengingat untuk mengubah waktu.',
                style: AppText.caption,
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'Pengingat hanya menyatakan bahwa sudah waktunya check-in. '
            'Isi catatan atau jurnalmu tidak pernah ditampilkan di notifikasi.',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}
