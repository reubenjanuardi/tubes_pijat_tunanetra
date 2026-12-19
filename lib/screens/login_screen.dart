import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

/// Login pelanggan & mitra. Field sama dengan form masuk inklusiva.id: email & password.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await signIn(email: _email.text, password: _password.text);
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      eyebrow: 'Pijat Tunanetra',
      title: 'Masuk',
      large: true,
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: contentPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Masuk untuk melanjutkan ke akun Anda.',
                style: appText(16, color: AppColors.ink600),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Email',
                hint: 'contoh@email.com',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: validEmail,
              ),
              const SizedBox(height: 12),
              PasswordField(
                label: 'Password',
                hint: 'Masukkan password',
                controller: _password,
                autofillHints: const [AutofillHints.password],
                validator: (v) => (v ?? '').isEmpty ? 'Wajib diisi.' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        AppButton(
          label: _loading ? 'Memproses…' : 'Masuk',
          large: true,
          onPressed: _masuk,
        ),
        AppButton(
          label: 'Belum punya akun? Daftar',
          large: true,
          secondary: true,
          onPressed: () =>
              Navigator.of(context).pushReplacementNamed('/register'),
        ),
      ],
    );
  }
}
