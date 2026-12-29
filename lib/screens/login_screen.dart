import 'package:flutter/material.dart';

import '../api.dart';
import '../widgets.dart';

/// Login pelanggan & mitra. Argumen route (opsional) adalah pesan yang
/// ditampilkan di atas form.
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
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (_loading || !validateForm(_formKey)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    // Sesinya berganti walaupun halaman ini ditutup saat menunggu, jadi beranda
    // tetap harus dibuka ulang.
    final nav = Navigator.of(context);
    try {
      await signIn(email: _email.text, password: _password.text);
      // Halaman ini bisa dibuka lewat alamat browser saat akun lain masih masuk.
      clearAccountData();
      nav.pushNamedAndRemoveUntil('/home', (_) => false);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pesan = ModalRoute.of(context)?.settings.arguments;
    return AppScreen(
      title: 'Masuk',
      subtitle: 'Untuk pelanggan dan mitra.',
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 20,
            children: [
              if (pesan is String && _error == null) Notice(pesan, live: true),
              AppTextField(
                label: 'Email',
                hint: 'contoh@email.com',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: validEmail,
              ),
              PasswordField(
                label: 'Password',
                controller: _password,
                autofillHints: const [AutofillHints.password],
                validator: (v) =>
                    (v ?? '').isEmpty ? 'Password wajib diisi.' : null,
                onSubmitted: _masuk,
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (_error != null) Notice(_error!, error: true),
        AppButton(
          label: _loading ? 'Memproses…' : 'Masuk',
          loading: _loading,
          onPressed: _masuk,
        ),
        AppButton(
          label: 'Belum punya akun? Daftar',
          style: AppButtonStyle.secondary,
          // Pilih peran bisa sudah ada di bawah layar ini; jangan menumpuknya.
          onPressed: () =>
              Navigator.of(context)
                  .pushNamedAndRemoveUntil('/register', (_) => false),
        ),
      ],
    );
  }
}
