import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/emotions.dart';
import '../../core/constants/triggers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/utils/date_utils.dart';
import '../../core/theme/app_text.dart';
import '../../models/mood_entry.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/daily_checkin_viewmodel.dart';
import '../../viewmodels/mood_viewmodel.dart';
import '../../viewmodels/nav_viewmodel.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/emotion_card.dart';
import '../../widgets/emotion_face.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/page_heading.dart';
import '../../widgets/section_title.dart';
import '../../widgets/page_header.dart';
import '../../widgets/segmented_pills.dart';
import '../../widgets/soft_card.dart';

/// Layar Check-in dengan tiga mode:
/// - Tab Check-in (default): bisa check-in baru, atau mengubah Daily Check-in hari ini.
/// - [editing] diisi: dibuka dari Mood Detail untuk mengedit satu catatan.
/// - [onboarding] true: onboarding Mood Check-in harian, tampil sekali sehari
///   jika pengguna belum check-in hari ini (diatur oleh AuthGate).
class CheckinScreen extends StatefulWidget {
  const CheckinScreen({super.key, this.editing, this.onboarding = false});
  final MoodEntry? editing;
  final bool onboarding;

  @override
  State<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends State<CheckinScreen> {
  String _type = 'daily';
  final Set<String> _emotions = {};
  final Set<String> _triggers = {};
  double _intensity = 3;
  final _noteCtrl = TextEditingController();
  bool _saving = false;

  /// True setelah pengguna menekan Simpan; dipakai untuk menampilkan validasi.
  bool _attempted = false;

  /// Penanda Daily Check-in terakhir yang sudah diterapkan ke form.
  /// Dipakai agar form ikut berubah jika data hari ini berubah dari tempat lain.
  String? _dailySig;

  static String _sigOf(MoodEntry? d) =>
      d == null ? 'none' : '${d.id}:${d.updatedAt.microsecondsSinceEpoch}';

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    if (e != null) {
      _applyEntry(e);
    } else {
      // Tampilkan Daily Check-in hari ini (jika ada) agar bisa diubah.
      final d = context.read<MoodViewModel>().todayDaily;
      _dailySig = _sigOf(d);
      if (d != null) _applyEntry(d);
    }
  }

  /// Sinkronkan form dengan Daily Check-in hari ini bila datanya berubah.
  void _syncWithDaily(MoodEntry? daily) {
    final sig = _sigOf(daily);
    if (sig == _dailySig) return;
    _dailySig = sig;
    if (_type != 'daily' || widget.editing != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        if (daily != null) {
          _applyEntry(daily);
        } else {
          _clearForm();
        }
      });
    });
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _applyEntry(MoodEntry e) {
    _type = e.entryType;
    _emotions
      ..clear()
      ..addAll(e.emotions);
    _triggers
      ..clear()
      ..addAll(e.triggers);
    _intensity = e.intensity.toDouble();
    _noteCtrl.text = e.note ?? '';
  }

  void _clearForm() {
    _emotions.clear();
    _triggers.clear();
    _intensity = 3;
    _noteCtrl.clear();
  }

  void _setType(String t) {
    if (t == _type) return;
    final daily = context.read<MoodViewModel>().todayDaily;
    setState(() {
      _type = t;
      if (t == 'daily' && daily != null) {
        _applyEntry(daily);
      } else {
        _clearForm();
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return; // cegah simpan ganda karena klik berulang
    final vm = context.read<MoodViewModel>();
    final nav = context.read<NavViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final daily = context.read<DailyCheckinViewModel>();

    // Validasi sebelum menyimpan.
    setState(() => _attempted = true);
    if (_emotions.isEmpty || _triggers.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _emotions.isEmpty
                ? 'Pilih minimal satu perasaan dulu ya.'
                : 'Pilih minimal satu hal yang terkait dengan perasaanmu.',
          ),
        ),
      );
      return;
    }
    final isUpdate =
        widget.editing != null || (_type == 'daily' && vm.todayDaily != null);
    setState(() => _saving = true);

    final error = await vm.saveEntry(
      editingId: widget.editing?.id,
      entryType: _type,
      emotions: _emotions.toList(),
      intensity: _intensity.round(),
      triggers: _triggers.toList(),
      note: _noteCtrl.text,
    );

    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isUpdate ? 'Perubahan check-in berhasil disimpan.' : 'Check-in tersimpan. Terima kasih sudah meluangkan waktu untuk dirimu.',
        ),
      ),
    );
    final saved = vm.lastSaved;
    if (widget.editing != null) {
      navigator.pop();
    } else if (widget.onboarding) {
      // AuthGate mengarahkan ke Beranda; halaman feedback tampil di atasnya.
      if (saved != null) {
        navigator.pushNamed(AppRoutes.moodFeedback, arguments: saved.id);
      }
      daily.markDone();
    } else {
      if (_type == 'daily') daily.markDone();
      if (_type == 'quick') setState(_clearForm);
      nav.go(0);
      // Feedback emosional + rekomendasi aktivitas untuk check-in yang baru disimpan.
      if (saved != null) {
        navigator.pushNamed(AppRoutes.moodFeedback, arguments: saved.id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodViewModel>();
    final isEditing = widget.editing != null;
    final isOnboarding = widget.onboarding;
    final hasDaily = mood.todayDaily != null;
    if (!isEditing) _syncWithDaily(mood.todayDaily);
    final userName = context.select<AuthViewModel, String>(
      (a) => a.user?.name ?? '',
    );

    final hint = _type == 'daily'
        ? (hasDaily
              ? 'Kamu sudah check-in harian hari ini. Ubah bila perasaanmu berubah, lalu simpan perubahan.'
              : 'Catatan utama perasaanmu hari ini (satu kali per hari).')
        : 'Check-in tambahan yang bisa kamu buat kapan saja.';

    final buttonLabel = isEditing
        ? 'Simpan perubahan'
        : (isOnboarding
              ? 'Simpan dan lanjut ke Beranda'
              : (_type == 'daily' && hasDaily
                    ? 'Simpan perubahan'
                    : 'Simpan check-in'));

    final selectedLabels = _emotions
        .map((id) => Emotions.byId(id).label)
        .toList();

    final content = ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        if (isOnboarding) ...[
          Text(
            '${AppDateUtils.greeting()}${userName.isEmpty ? '' : ', $userName'}',
            style: AppText.bodySoft.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(AppDateUtils.formatFull(DateTime.now()), style: AppText.caption),
          const SizedBox(height: 16),
        ],
        if (!isEditing) ...[
          if (isOnboarding)
            const PageHeading(light: 'Bagaimana perasaanmu', bold: 'hari ini?')
          else
            const PageHeader(light: 'Bagaimana perasaanmu', bold: 'hari ini?'),
          const SizedBox(height: AppDimens.headerGap),
          if (isOnboarding)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                'Luangkan satu menit untuk mengenali suasana hatimu hari ini. '
                'Catatan ini membantumu melihat pola perasaan dari hari ke hari.',
                style: AppText.bodySoft,
              ),
            )
          else
            SegmentedPills(
              labels: const ['Check-in harian', 'Check-in cepat'],
              selectedIndex: _type == 'daily' ? 0 : 1,
              onChanged: (i) => _setType(i == 0 ? 'daily' : 'quick'),
            ),
          if (!isOnboarding) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(hint, style: AppText.caption.copyWith(fontSize: 13)),
            ),
          ],
        ],
        const SectionTitle('1. Pilih perasaanmu'),
        const Text('Boleh lebih dari satu.', style: AppText.caption),
        const SizedBox(height: 12),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 120,
          ),
          children: [
            for (final e in Emotions.all)
              EmotionCard(
                emotion: e,
                selected: _emotions.contains(e.id),
                onTap: () => setState(() {
                  if (!_emotions.add(e.id)) _emotions.remove(e.id);
                }),
              ),
          ],
        ),
        if (_attempted && _emotions.isEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Pilih minimal satu perasaan.',
            style: AppText.caption.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _emotions.isEmpty
              ? const Text(
                  'Belum ada perasaan yang dipilih.',
                  key: ValueKey('none'),
                  style: AppText.caption,
                )
              : Row(
                  key: const ValueKey('some'),
                  children: [
                    for (final id in _emotions.take(3))
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: EmotionFace(
                          emotion: Emotions.byId(id),
                          size: 28,
                          color: Emotions.byId(id).boldFace,
                          featureColor: Emotions.byId(id).boldFeature,
                        ),
                      ),
                    Expanded(
                      child: Text(
                        'Dipilih: ${selectedLabels.join(', ')}',
                        style: AppText.title.copyWith(fontSize: 14),
                      ),
                    ),
                  ],
                ),
        ),
        const SectionTitle('2. Seberapa kuat perasaannya?'),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${_intensity.round()}',
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                  Text(
                    ' / 5',
                    style: AppText.bodySoft.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      intensityLabels[_intensity.round() - 1],
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var level = 1; level <= 5; level++)
                    Expanded(
                      child: _IntensityOption(
                        level: level,
                        label: intensityLabels[level - 1],
                        selected: _intensity.round() == level,
                        onTap: () =>
                            setState(() => _intensity = level.toDouble()),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppDimens.radiusSmall),
                ),
                child: Text(
                  intensityDescriptions[_intensity.round() - 1],
                  style: AppText.body.copyWith(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('3. Apa yang terkait dengan perasaan ini?'),
        const Text('Pilih minimal satu.', style: AppText.caption),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in Triggers.all)
              FilterChip(
                avatar: Icon(t.icon, size: 18),
                label: Text(t.label),
                selected: _triggers.contains(t.id),
                onSelected: (s) => setState(() {
                  if (s) {
                    _triggers.add(t.id);
                  } else {
                    _triggers.remove(t.id);
                  }
                }),
              ),
          ],
        ),
        if (_attempted && _triggers.isEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Pilih minimal satu hal yang terkait.',
            style: AppText.caption.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SectionTitle('4. Catatan (opsional)'),
        TextField(
          controller: _noteCtrl,
          maxLines: 3,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Tulis catatan singkat...',
          ),
        ),
        const SizedBox(height: 12),
        LoadingButton(label: buttonLabel, loading: _saving, onPressed: _save),
      ],
    );

    if (isEditing) return AppScaffold(title: 'Ubah check-in', body: content);
    if (isOnboarding) return AppScaffold(body: content);
    return content;
  }
}

/// Satu pilihan intensitas (lingkaran angka + keterangan singkat).
class _IntensityOption extends StatelessWidget {
  const _IntensityOption({
    required this.level,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final int level;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Intensitas $level dari 5, $label',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.primary : Colors.white,
                border: Border.all(
                  color: selected
                      ? AppColors.primary
                      : AppColors.inkSoft.withAlpha(120),
                  width: 2,
                ),
              ),
              child: Text(
                '$level',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : AppColors.ink,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected ? AppColors.primaryDark : AppColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
