import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';

/// Pilih daftar sebagai pelanggan atau mitra.
class RegisterChoiceScreen extends StatelessWidget {
  const RegisterChoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = Navigator.of(context);
    return AppScreen(
      title: 'Daftar sebagai siapa?',
      subtitle: 'Pilih satu. Isian berikutnya mengikuti pilihan Anda.',
      body: Column(
        spacing: 16,
        children: [
          _RoleCard(
            title: 'Pelanggan',
            subtitle: 'Saya ingin memesan jasa pijat.',
            image: 'assets/images/onboarding_2.jpg',
            focus: const Alignment(-0.45, 0.3),
            onTap: () => nav.pushNamed('/register/pelanggan'),
          ),
          _RoleCard(
            title: 'Mitra',
            subtitle: 'Saya terapis dan ingin menerima pesanan.',
            image: 'assets/images/onboarding_1.jpg',
            focus: const Alignment(0.3, -0.6),
            onTap: () => nav.pushNamed('/register/mitra'),
          ),
        ],
      ),
      actions: [
        AppButton(
          label: 'Sudah punya akun? Masuk',
          style: AppButtonStyle.secondary,
          onPressed: () => nav.pushReplacementNamed('/login'),
        ),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.image,
    required this.focus,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String image;

  /// Bagian foto yang tetap terlihat saat dipotong.
  final Alignment focus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final photo = Image.asset(
      image,
      fit: BoxFit.cover,
      alignment: focus,
      excludeFromSemantics: true,
    );
    final text = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          DisplayTitle(title, size: 24),
          Text(subtitle, style: appText(16, color: AppColors.inkMuted)),
        ],
      ),
    );
    // Teks besar butuh seluruh lebar kartu, jadi foto pindah ke atas.
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 21;
    return Tappable(
      color: AppColors.plum50,
      borderColor: AppColors.line,
      radius: AppRadius.card,
      onTap: onTap,
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 120, child: photo),
                text,
              ],
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: 112, child: photo),
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 136),
                      child: text,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
