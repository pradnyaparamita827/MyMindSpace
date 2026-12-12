import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_dimens.dart';
import '../viewmodels/nav_viewmodel.dart';
import 'page_heading.dart';

/// Header seragam untuk halaman tab Bottom Navigation:
/// `[ <- ] Judul` satu baris, ikon dan judul sejajar di tengah vertikal.
///
/// Tab bukan halaman yang ditumpuk, jadi tombol Back membawa pengguna ke tab
/// Beranda (sama dengan tombol kembali sistem Android). Halaman non-tab memakai
/// AppBar dari AppScaffold yang gayanya disamakan.
/// Jarak ke konten di bawahnya: [AppDimens.headerGap].
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, this.light = '', required this.bold});

  final String light;
  final String bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Kembali ke Beranda',
          onPressed: () => context.read<NavViewModel>().go(0),
          icon: const Icon(
            Icons.arrow_back,
            size: AppDimens.iconMd,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(width: AppDimens.gapSm),
        Expanded(
          child: PageHeading(light: light, bold: bold),
        ),
      ],
    );
  }
}
