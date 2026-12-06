import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/validators.dart';
import '../../repositories/auth_repository.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/soft_card.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final vm = context.read<AuthViewModel>();
    final email = _emailCtrl.text.trim().toLowerCase();
    // Setelah login berhasil, AuthGate otomatis memulai sesi akun
    // (memuat data akun, lalu check-in harian atau Beranda).
    await vm.login(email, _passCtrl.text);
  }

  void _fillDemo() {
    context.read<AuthViewModel>().clearError();
    _emailCtrl.text = AuthRepository.demoEmail;
    _passCtrl.text = AuthRepository.demoPassword;
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    return AppScaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: AppLogo()),
                  const SizedBox(height: 20),
                  const Text(
                    AppStrings.appName,
                    textAlign: TextAlign.center,
                    style: AppText.h1,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    AppStrings.tagline,
                    textAlign: TextAlign.center,
                    style: AppText.bodySoft,
                  ),
                  const SizedBox(height: 28),
                  const Text('Masuk ke akunmu', style: AppText.h2),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      hintText: 'Email',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    validator: Validators.email,
                    onChanged: (_) => vm.clearError(),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _passCtrl,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
                        icon: Icon(_obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: Validators.password,
                    onChanged: (_) => vm.clearError(),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.forgotPassword),
                      child: const Text('Lupa password?'),
                    ),
                  ),
                  if (vm.error != null) ...[
                    InfoBanner(message: vm.error!, kind: BannerKind.error),
                    const SizedBox(height: 12),
                  ],
                  LoadingButton(label: 'Masuk', loading: vm.loading, onPressed: _submit),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Belum punya akun?'),
                      TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.register),
                        child: const Text('Daftar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SoftCard(
                    color: AppColors.butter.withAlpha(170),
                    onTap: _fillDemo,
                    child: Row(
                      children: [
                        const Icon(Icons.science_outlined, color: AppColors.ink),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Coba akun demo', style: AppText.title),
                              Text(
                                'Berisi data contoh agar kamu bisa melihat semua fitur. '
                                'Ketuk untuk mengisi form.',
                                style: AppText.caption,
                              ),
                            ],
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
