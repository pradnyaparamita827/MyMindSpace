import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_text.dart';
import '../../core/utils/validators.dart';
import '../../repositories/auth_repository.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/info_banner.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/page_heading.dart';

/// Halaman lupa password.
/// Selama layanan akun online belum terhubung, halaman ini jujur menyatakan
/// bahwa email reset belum bisa dikirim. Strukturnya sudah siap: cukup isi
/// AuthRepository.sendPasswordReset dengan Firebase Auth nanti.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  String? _message;
  bool _sent = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final vm = context.read<AuthViewModel>();
    final message = await vm.sendPasswordReset(_emailCtrl.text.trim());
    if (!mounted) return;
    setState(() {
      _message = message;
      _sent = message == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthViewModel>().loading;
    return AppScaffold(
      title: 'Lupa password',
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeading(light: 'Atur ulang', bold: 'password'),
              const SizedBox(height: 8),
              Text(
                AuthRepository.supportsPasswordReset
                    ? 'Masukkan email akunmu. Kami akan mengirim tautan untuk membuat password baru.'
                    : 'Atur ulang password lewat email belum tersedia di versi ini.',
                style: AppText.bodySoft,
              ),
              if (!AuthRepository.supportsPasswordReset) ...[
                const SizedBox(height: 16),
                const InfoBanner(
                  title: 'Belum tersedia',
                  message:
                      'Pengiriman email reset akan aktif setelah server memiliki layanan email. '
                      'Sementara itu, jika lupa password, silakan buat akun baru.',
                  kind: BannerKind.warning,
                ),
              ],
              const SizedBox(height: 20),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  hintText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
                validator: Validators.email,
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                InfoBanner(message: _message!, kind: BannerKind.info),
              ],
              if (_sent) ...[
                const SizedBox(height: 12),
                const InfoBanner(
                  message:
                      'Tautan reset sudah dikirim. Cek kotak masuk emailmu.',
                  kind: BannerKind.success,
                ),
              ],
              const SizedBox(height: 24),
              LoadingButton(
                label: 'Kirim tautan reset',
                loading: loading,
                onPressed: _submit,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kembali ke halaman masuk'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
