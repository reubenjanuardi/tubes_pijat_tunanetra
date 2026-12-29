import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

/// Register akun pelanggan atau mitra.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.role});

  final Role role;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _ulangi = TextEditingController();
  Gender? _gender;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _password.dispose();
    _ulangi.dispose();
    super.dispose();
  }

  String? _validNama(String? v) =>
      (v ?? '').trim().isEmpty ? 'Nama lengkap wajib diisi.' : null;

  String? _validPassword(String? v) =>
      (v ?? '').length < 6 ? 'Password minimal 6 karakter.' : null;

  String? _validUlangi(String? v) =>
      v != _password.text ? 'Password tidak sama.' : null;

  Future<void> _daftar() async {
    if (_loading || !validateForm(_formKey)) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await signUp(
        role: widget.role,
        email: _email.text,
        fullName: _nama.text,
        password: _password.text,
        gender: _gender,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        '/login',
        arguments: 'Pendaftaran berhasil. Silakan masuk.',
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Daftar sebagai ${widget.role.name}',
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 20,
            children: [
              AppTextField(
                label: 'Nama lengkap',
                controller: _nama,
                keyboardType: TextInputType.name,
                autofillHints: const [AutofillHints.name],
                textCapitalization: TextCapitalization.words,
                validator: _validNama,
              ),
              if (widget.role == Role.mitra)
                _GenderField(onChanged: (gender) => _gender = gender),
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
                helper: 'Minimal 6 karakter',
                controller: _password,
                autofillHints: const [AutofillHints.newPassword],
                validator: _validPassword,
              ),
              PasswordField(
                label: 'Ulangi password',
                controller: _ulangi,
                autofillHints: const [AutofillHints.newPassword],
                validator: _validUlangi,
                onSubmitted: _daftar,
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (_error != null) Notice(_error!, error: true),
        AppButton(
          label: _loading ? 'Mendaftar…' : 'Daftar',
          loading: _loading,
          onPressed: _daftar,
        ),
        AppButton(
          label: 'Sudah punya akun? Masuk',
          style: AppButtonStyle.secondary,
          onPressed: () => Navigator.of(context).pushReplacementNamed('/login'),
        ),
      ],
    );
  }
}

/// Dipakai saat pelanggan meminta terapis pria atau wanita.
class _GenderField extends StatelessWidget {
  const _GenderField({required this.onChanged});
  final ValueChanged<Gender> onChanged;

  @override
  Widget build(BuildContext context) => FormField<Gender>(
    validator: (gender) => gender == null ? 'Pilih jenis kelamin Anda.' : null,
    autovalidateMode: AutovalidateMode.onUserInteractionIfError,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text('Jenis kelamin', style: appText(16, weight: FontWeight.w600)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final gender in Gender.values)
              ChoiceTile(
                label: gender.label,
                selected: gender == field.value,
                onTap: () {
                  field.didChange(gender);
                  onChanged(gender);
                },
              ),
          ],
        ),
        if (field.errorText != null)
          Semantics(liveRegion: true, child: FieldError(field.errorText!)),
        Text(
          'Pelanggan bisa meminta terapis pria atau wanita.',
          style: appText(15, color: AppColors.inkMuted),
        ),
      ],
    ),
  );
}
