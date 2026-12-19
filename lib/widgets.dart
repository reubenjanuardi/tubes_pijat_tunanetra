import 'package:flutter/material.dart';

import 'theme.dart';

/// Kerangka layar: header + konten + (opsional) tombol sticky di bawah.
class AppScreen extends StatelessWidget {
  const AppScreen({
    super.key,
    required this.title,
    required this.body,
    this.showBack = false,
    this.actions = const [],
    this.eyebrow,
    this.large = false,
  });

  final String title;
  final Widget body;
  final bool showBack;
  final List<Widget> actions;

  /// Label kecil di atas judul (mis. "Mitra terapis").
  final String? eyebrow;

  /// Gaya terapis di Figma: judul 24, tombol back 56.
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: title,
              showBack: showBack,
              eyebrow: eyebrow,
              large: large,
            ),
            Expanded(child: body),
            if (actions.isNotEmpty) StickyActions(children: actions),
          ],
        ),
      ),
    );
  }
}

class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.showBack = false,
    this.eyebrow,
    this.large = false,
  });

  final String title;
  final bool showBack;
  final String? eyebrow;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            if (showBack) ...[
              Semantics(
                button: true,
                label: 'Kembali',
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  borderRadius: BorderRadius.circular(24),
                  child: SizedBox.square(
                    dimension: large ? 56 : 48,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('‹', style: appText(28, height: 1)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Semantics(
                header: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (eyebrow != null)
                      Text(
                        eyebrow!,
                        style: appText(
                          12,
                          weight: FontWeight.w600,
                          color: AppColors.accent600,
                          height: 1.4,
                        ),
                      ),
                    Text(
                      title,
                      style: appText(
                        large ? 24 : 22,
                        weight: FontWeight.w700,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StickyActions extends StatelessWidget {
  const StickyActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            children[i],
          ],
        ],
      ),
    );
  }
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.secondary = false,
    this.large = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool secondary;

  /// "Large therapist button" di Figma: tinggi 64, teks 18.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
      side: BorderSide(
        color: secondary ? AppColors.gold600 : AppColors.highContrast,
      ),
    );
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: Size.fromHeight(large ? 64 : 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          backgroundColor: secondary ? AppColors.gold400 : AppColors.primary600,
          foregroundColor: secondary ? AppColors.ink900 : Colors.white,
          shape: shape,
        ),
        child: Text(
          label,
          style: appText(
            large ? 18 : 16,
            weight: FontWeight.w600,
            color: secondary ? AppColors.ink900 : Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Kartu hijau muda berbingkai hitam (judul + deskripsi).
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.titleSize = 16,
    this.subtitleSize = 14,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final double titleSize;
  final double subtitleSize;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.card);
    return Material(
      color: AppColors.primary50,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: AppColors.highContrast),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: appText(titleSize, weight: FontWeight.w600)),
                Text(
                  subtitle,
                  style: appText(subtitleSize, color: AppColors.ink600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Input berlabel sesuai design "Nomor HP" (label 14 medium, kotak radius 12).
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.keyboardType,
    this.autofillHints,
    this.validator,
    this.textCapitalization = TextCapitalization.none,
    this.obscureText = false,
    this.suffixIcon,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final TextCapitalization textCapitalization;
  final bool obscureText;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: const BorderSide(color: AppColors.line),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: appText(14, weight: FontWeight.w500)),
        const SizedBox(height: 8),
        // Label visual di atas; Semantics agar pembaca layar mengaitkannya ke input.
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            autofillHints: autofillHints,
            validator: validator,
            textCapitalization: textCapitalization,
            obscureText: obscureText,
            style: appText(16),
            decoration: InputDecoration(
              hintText: hint,
              suffixIcon: suffixIcon,
              hintStyle: appText(16, color: AppColors.ink600),
              filled: true,
              fillColor: AppColors.surface,
              isDense: true,
              contentPadding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(minHeight: 52),
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(
                  color: AppColors.primary600,
                  width: 2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// [AppTextField] untuk password dengan tombol tampilkan/sembunyikan.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.validator,
    this.autofillHints,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final Iterable<String>? autofillHints;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => AppTextField(
    label: widget.label,
    hint: widget.hint,
    controller: widget.controller,
    obscureText: _hidden,
    autofillHints: widget.autofillHints,
    validator: widget.validator,
    suffixIcon: IconButton(
      onPressed: () => setState(() => _hidden = !_hidden),
      tooltip: _hidden ? 'Tampilkan password' : 'Sembunyikan password',
      icon: Icon(
        _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        color: AppColors.ink600,
      ),
    ),
  );
}

/// Validasi email sederhana, dipakai register & login.
String? validEmail(String? v) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim())
    ? null
    : 'Masukkan email yang valid.';

/// Padding konten standar dari design (20 samping, 12 atas, 16 bawah).
const contentPadding = EdgeInsets.fromLTRB(20, 12, 20, 16);
