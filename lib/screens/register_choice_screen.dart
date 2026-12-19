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
      title: 'Daftar',
      large: true,
      body: SingleChildScrollView(
        padding: contentPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Anda ingin mendaftar sebagai apa?',
              style: appText(16, color: AppColors.ink600),
            ),
            const SizedBox(height: 12),
            InfoCard(
              title: 'Pelanggan',
              subtitle: 'Saya ingin memesan jasa pijat tunanetra.',
              titleSize: 18,
              subtitleSize: 16,
              onTap: () => nav.pushNamed('/register/pelanggan'),
            ),
            const SizedBox(height: 12),
            InfoCard(
              title: 'Mitra',
              subtitle: 'Saya terapis pijat dan ingin menerima pesanan.',
              titleSize: 18,
              subtitleSize: 16,
              onTap: () => nav.pushNamed('/register/mitra'),
            ),
          ],
        ),
      ),
      actions: [
        AppButton(
          label: 'Sudah punya akun? Masuk',
          large: true,
          secondary: true,
          onPressed: () => nav.pushReplacementNamed('/login'),
        ),
      ],
    );
  }
}
