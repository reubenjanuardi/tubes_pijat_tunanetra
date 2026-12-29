import 'package:flutter/material.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

/// Beranda pelanggan. Sementara: baru sapaan dan tombol keluar, sampai fitur
/// pemesanan dibuat.
class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) => AppScreen(
    title: 'Halo, ${firstName(session, fallback: 'Pelanggan')}',
    body: Text(
      'Akun Anda sudah siap. Pemesanan pijat masih dibuat.',
      style: appText(18, color: AppColors.inkMuted),
    ),
    actions: [
      AppButton(
        label: 'Keluar',
        style: AppButtonStyle.secondary,
        onPressed: () => signOut(context),
      ),
    ],
  );
}
