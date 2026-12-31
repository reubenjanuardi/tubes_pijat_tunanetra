import 'package:flutter/material.dart';

import '../mitra.dart';
import '../phone.dart';
import '../theme.dart';
import '../widgets.dart';

/// Hubungi pendamping. Hanya untuk dibaca dan menelepon, supaya kontaknya tidak
/// terhapus saat mitra sedang butuh bantuan.
class AssistanceScreen extends StatefulWidget {
  const AssistanceScreen({super.key});

  @override
  State<AssistanceScreen> createState() => _AssistanceScreenState();
}

class _AssistanceScreenState extends State<AssistanceScreen> {
  /// Pendamping yang teleponnya gagal dibuka.
  Companion? _failed;

  @override
  void initState() {
    super.initState();
    // Kontak yang sudah dimuat langsung dipakai, tidak menunggu jaringan.
    if (!mitra.loaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => mitra.refresh());
    }
  }

  Future<void> _call(Companion companion) async {
    setState(() => _failed = null);
    final opened = await openDialer(companion.phone);
    if (mounted && !opened) setState(() => _failed = companion);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: mitra,
    builder: (context, _) => AppScreen(
      title: 'Bantuan pendamping',
      subtitle: 'Hubungi orang yang Anda percaya.',
      body: DataView(
        loaded: mitra.loaded,
        error: mitra.loaded ? null : mitra.error,
        onRetry: mitra.refresh,
        child: (_) => mitra.companions.isEmpty ? _empty() : _contacts(),
      ),
    ),
  );

  Widget _empty() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 24,
    children: [
      const SoftPanel(
        title: 'Belum ada pendamping',
        note:
            'Simpan keluarga, tetangga, atau relawan yang bisa membantu Anda.',
      ),
      AppButton(
        label: 'Tambah pendamping',
        onPressed: () =>
            Navigator.of(context).pushNamed('/mitra/pendamping/baru'),
      ),
    ],
  );

  Widget _contacts() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      if (_failed case final failed?)
        Notice(
          'Aplikasi telepon tidak bisa dibuka. Hubungi ${failed.name} di '
          '${phoneGroups(failed.phone)}.',
          error: true,
        ),
      for (final c in mitra.companions) _Contact(c, onCall: () => _call(c)),
    ],
  );
}

/// Kotaknya sama dengan di Kelola pendamping, tetapi yang bisa ditekan hanya
/// tombolnya.
class _Contact extends StatelessWidget {
  const _Contact(this.companion, {required this.onCall});

  final Companion companion;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.line, width: 1.5),
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: CompanionInfo(
      companion,
      action: Padding(
        padding: const EdgeInsets.only(top: 8),
        // Pembaca layar menyebut namanya juga, karena tombolnya bisa lebih dari
        // satu.
        child: MergeSemantics(
          child: Semantics(
            label: companion.name,
            child: AppButton(label: 'Hubungi', onPressed: onCall),
          ),
        ),
      ),
    ),
  );
}
