import 'package:flutter/material.dart';

import '../core/theme/app_dimens.dart';
import 'gradient_background.dart';

/// Scaffold standar untuk halaman non-tab (punya AppBar + latar gradien).
/// Konten dibatasi lebarnya agar tetap rapi di layar lebar.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    this.title,
    required this.body,
    this.actions,
    this.floatingActionButton,
  });

  final String? title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: title == null
            ? null
            : AppBar(title: Text(title!), actions: actions),
        floatingActionButton: floatingActionButton,
        body: SafeArea(
          top: title == null,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppDimens.maxContentWidth,
              ),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}
