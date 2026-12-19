import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

/// Register akun pelanggan atau mitra. Field sama dengan form daftar di
/// inklusiva.id: nama lengkap, email, password, ulangi password.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.mitra});

  final bool mitra;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _ulangi = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _password.dispose();
    _ulangi.dispose();
    super.dispose();
  }

  String? _wajib(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Wajib diisi.' : null;

  String? _validPassword(String? v) =>
      (v ?? '').length < 6 ? 'Minimal 6 karakter.' : null;

  String? _validUlangi(String? v) =>
      v != _password.text ? 'Password tidak sama.' : null;

  Future<void> _daftar() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await signUp(
        idUserRole: widget.mitra ? idUserRoleMitra : idUserRolePelanggan,
        email: _email.text,
        fullName: _nama.text,
        password: _password.text,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Pendaftaran berhasil. Silakan masuk.')),
      );
      Navigator.of(context).pushReplacementNamed('/login');
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      eyebrow: widget.mitra ? 'Mitra terapis' : 'Pelanggan',
      title: widget.mitra ? 'Daftar sebagai mitra' : 'Daftar sebagai pelanggan',
      large: true,
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: contentPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Isi data akun. Dokumen verifikasi dilengkapi setelah Anda masuk.',
                style: appText(16, color: AppColors.ink600),
              ),
              const SizedBox(height: 12),
              InfoCard(
                title: widget.mitra
                    ? 'Anda mendaftar sebagai mitra.'
                    : 'Anda mendaftar sebagai pelanggan.',
                subtitle: widget.mitra
                    ? 'Pesanan baru bisa diterima setelah admin menyetujui verifikasi.'
                    : 'Pesan terapis pijat tunanetra setelah Anda masuk.',
                titleSize: 18,
                subtitleSize: 16,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Nama lengkap *',
                hint: 'Masukkan nama lengkap',
                controller: _nama,
                autofillHints: const [AutofillHints.name],
                textCapitalization: TextCapitalization.words,
                validator: _wajib,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Email *',
                hint: 'contoh@email.com',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: validEmail,
              ),
              const SizedBox(height: 12),
              PasswordField(
                label: 'Password *',
                hint: 'Minimal 6 karakter',
                controller: _password,
                autofillHints: const [AutofillHints.newPassword],
                validator: _validPassword,
              ),
              const SizedBox(height: 12),
              PasswordField(
                label: 'Ulangi password *',
                hint: 'Ketik ulang password',
                controller: _ulangi,
                validator: _validUlangi,
              ),
            ],
          ),
        ),
      ),
      actions: [
        AppButton(
          label: _loading ? 'Mendaftar…' : 'Daftar',
          large: true,
          onPressed: _daftar,
        ),
        AppButton(
          label: 'Sudah punya akun? Masuk',
          large: true,
          secondary: true,
          onPressed: () => Navigator.of(context).pushReplacementNamed('/login'),
        ),
      ],
    );
  }
}
