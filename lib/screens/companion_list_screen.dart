import 'package:flutter/material.dart';

import '../mitra.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';

/// Kelola pendamping: daftar kontak, dan jalan ke layar tambah atau ubah.
class CompanionListScreen extends StatefulWidget {
  const CompanionListScreen({super.key});

  @override
  State<CompanionListScreen> createState() => _CompanionListScreenState();
}

class _CompanionListScreenState extends State<CompanionListScreen> {
  /// Hasil dari layar tambah atau ubah, misalnya "Rina disimpan."
  String? _result;

  @override
  void initState() {
    super.initState();
    // Setelah frame pertama: refresh memberi tahu widget lain.
    WidgetsBinding.instance.addPostFrameCallback((_) => mitra.refresh());
  }

  Future<void> _open(String route, [int? id]) async {
    setState(() => _result = null);
    final result = await Navigator.of(context).pushNamed(route, arguments: id);
    if (mounted) setState(() => _result = result as String?);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: mitra,
    builder: (context, _) => AppScreen(
      title: 'Kelola pendamping',
      subtitle: 'Orang yang bisa Anda hubungi saat butuh bantuan.',
      body: DataView(
        loaded: mitra.loaded,
        error: mitra.error,
        onRetry: mitra.refresh,
        child: (_) => _list(),
      ),
      actions: [
        if (mitra.loaded && mitra.companions.length < maxCompanions)
          AppButton(
            label: 'Tambah pendamping',
            onPressed: () => _open('/mitra/pendamping/baru'),
          ),
      ],
    ),
  );

  Widget _list() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      if (_result != null) Notice(_result!, live: settings.voice),
      if (mitra.companions.isEmpty)
        const SoftPanel(
          title: 'Belum ada pendamping',
          note: 'Simpan keluarga, tetangga, atau relawan yang bisa membantu Anda.',
        ),
      for (final c in mitra.companions)
        _CompanionTile(c, onTap: () => _open('/mitra/pendamping/ubah', c.id)),
      if (mitra.companions.length >= maxCompanions)
        const Notice(
          'Pendamping sudah $maxCompanions, jumlah paling banyak. Hapus salah '
          'satu untuk menambah yang baru.',
        ),
    ],
  );
}

class _CompanionTile extends StatelessWidget {
  const _CompanionTile(this.companion, {required this.onTap});

  final Companion companion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    color: AppColors.surface,
    borderColor: AppColors.line,
    radius: AppRadius.card,
    onTap: onTap,
    child: CompanionInfo(
      companion,
      action: Text(
        'Ubah atau hapus',
        style: appText(16, weight: FontWeight.w700, color: AppColors.plum),
      ),
    ),
  );
}
