import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/emotions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_text.dart';
import '../../viewmodels/onboarding_viewmodel.dart';
import '../../widgets/emotion_face.dart';
import '../../widgets/gradient_background.dart';

class _OnboardingPage {
  const _OnboardingPage(
    this.title,
    this.description,
    this.background,
    this.illustration,
  );
  final String title;
  final String description;
  final Color background;
  final Widget illustration;
}

/// Pengantar tiga halaman untuk pengguna baru.
/// [replay] = true saat dibuka ulang dari Profil (tidak mengubah status tersimpan).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});
  final bool replay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = <_OnboardingPage>[
    _OnboardingPage(
      'Know Your Feelings',
      'Kenali dan beri nama pada perasaanmu. Pilih satu atau beberapa emosi '
          'lewat check-in yang singkat.',
      AppColors.butter,
      _FeelingsIllustration(),
    ),
    _OnboardingPage(
      'Express Yourself',
      'Catat mood dalam hitungan detik, lalu tuangkan pikiranmu di jurnal '
          'pribadi yang hanya bisa kamu baca.',
      AppColors.peach,
      _ExpressIllustration(),
    ),
    _OnboardingPage(
      'Understand Your Patterns',
      'Lihat riwayat di kalender dan insight sederhana dari catatanmu '
          'untuk memahami pola perasaanmu.',
      AppColors.skyBlue,
      _PatternsIllustration(),
    ),
  ];

  bool get _isLast => _page == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _back() {
    _controller.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  void _finish() {
    if (widget.replay) {
      Navigator.of(context).pop();
    } else {
      // AuthGate akan otomatis menampilkan halaman berikutnya.
      context.read<OnboardingViewModel>().complete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppDimens.maxContentWidth,
              ),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 12, 0),
                      child: TextButton(
                        onPressed: _finish,
                        child: Text(widget.replay ? 'Tutup' : 'Lewati'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: _pages.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (context, i) =>
                          _PageContent(page: _pages[i]),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _pages.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _page ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _page
                                ? AppColors.primary
                                : AppColors.primary.withAlpha(60),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                    child: Row(
                      children: [
                        if (_page > 0) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _back,
                              child: const Text('Kembali'),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: _next,
                            child: Text(
                              _isLast
                                  ? (widget.replay
                                        ? 'Selesai'
                                        : 'Mulai Sekarang')
                                  : 'Lanjut',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PageContent extends StatelessWidget {
  const _PageContent({required this.page});
  final _OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    // Konten (ilustrasi + judul + deskripsi) berada di tengah area antara
    // tombol Lewati dan indikator halaman. Tetap bisa di-scroll di layar pendek.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 260,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: page.background.withAlpha(150),
                    borderRadius: BorderRadius.circular(36),
                  ),
                  child: Center(child: page.illustration),
                ),
                const SizedBox(height: 32),
                Semantics(
                  header: true,
                  child: Text(
                    page.title,
                    textAlign: TextAlign.center,
                    style: AppText.h1,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  page.description,
                  textAlign: TextAlign.center,
                  style: AppText.bodySoft.copyWith(fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Halaman 1: beberapa wajah emosi.
class _FeelingsIllustration extends StatelessWidget {
  const _FeelingsIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 250,
      height: 220,
      child: Stack(
        children: [
          Positioned(
            left: 8,
            top: 16,
            child: EmotionFace(emotion: Emotions.byId('calm'), size: 60),
          ),
          Positioned(
            right: 8,
            top: 28,
            child: EmotionFace(emotion: Emotions.byId('stressed'), size: 56),
          ),
          Positioned(
            left: 24,
            bottom: 12,
            child: EmotionFace(emotion: Emotions.byId('tired'), size: 52),
          ),
          Positioned(
            right: 20,
            bottom: 16,
            child: EmotionFace(emotion: Emotions.byId('sad'), size: 58),
          ),
          Center(
            child: EmotionFace(emotion: Emotions.byId('happy'), size: 104),
          ),
        ],
      ),
    );
  }
}

/// Halaman 2: kartu check-in dan jurnal.
class _ExpressIllustration extends StatelessWidget {
  const _ExpressIllustration();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 220,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Check-in', style: AppText.title),
              const SizedBox(height: 10),
              Row(
                children: [
                  EmotionFace(emotion: Emotions.byId('happy'), size: 40),
                  const SizedBox(width: 8),
                  EmotionFace(emotion: Emotions.byId('calm'), size: 40),
                  const SizedBox(width: 8),
                  EmotionFace(emotion: Emotions.byId('tired'), size: 40),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: 220,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.darkCard,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Row(
            children: [
              Icon(Icons.edit_note_rounded, color: Colors.white, size: 30),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Jurnal pribadi',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Halaman 3: mini grafik dan kalender.
class _PatternsIllustration extends StatelessWidget {
  const _PatternsIllustration();

  @override
  Widget build(BuildContext context) {
    const heights = [34.0, 58.0, 44.0, 80.0, 52.0, 70.0, 40.0];
    return Container(
      width: 240,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,
                color: AppColors.skyDeep,
                size: 20,
              ),
              SizedBox(width: 8),
              Expanded(child: Text('Insight mingguan', style: AppText.title)),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 90,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final h in heights)
                  Container(
                    width: 22,
                    height: h,
                    decoration: BoxDecoration(
                      color: h == 80 ? AppColors.primary : AppColors.peach,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
