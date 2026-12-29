import 'package:flutter/material.dart';

import '../mitra.dart';
import '../settings.dart';
import '../widgets.dart';

/// Minta pendamping untuk berangkat ke lokasi.
class AssistanceScreen extends StatelessWidget {
  const AssistanceScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: mitra,
    builder: (context, _) {
      final requested = mitra.helpRequested;
      return AppScreen(
        title: 'Bantuan pendamping',
        subtitle: 'Kami membantu Anda berangkat dan tiba dengan nyaman.',
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            // Harus jelas: jangan sampai pengguna menunggu orang yang
            // tidak pernah dihubungi.
            const Notice(
              'Ini masih simulasi. Tidak ada pendamping yang benar-benar '
              'dihubungi.',
            ),
            if (requested) ...[
              Notice(
                'Permintaan simulasi diterima.',
                key: const ValueKey('diterima'),
                live: settings.voice,
              ),
              const BigFact(
                label: 'Contoh perkiraan tiba',
                value: '5 menit',
                title: 'Stevy R. J.',
                note: 'Pendamping, menuju lokasi Anda',
              ),
            ],
          ],
        ),
        actions: [
          AppButton(
            label: requested ? 'Batalkan permintaan' : 'Hubungi pendamping',
            style: requested
                ? AppButtonStyle.secondary
                : AppButtonStyle.primary,
            onPressed: mitra.toggleHelp,
          ),
        ],
      );
    },
  );
}
