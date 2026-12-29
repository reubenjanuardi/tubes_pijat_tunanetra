import 'package:flutter/material.dart';

import '../mitra.dart';
import '../widgets.dart';

/// Daftar pesanan yang menunggu jawaban, dibatalkan pelanggan, dan ditolak.
class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  @override
  void initState() {
    super.initState();
    // Setelah frame pertama: refresh memberi tahu widget lain.
    WidgetsBinding.instance.addPostFrameCallback((_) => mitra.refresh());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: mitra,
    builder: (context, _) => AppScreen(
      title: 'Pesanan masuk',
      body: DataView(
        loaded: mitra.loaded,
        error: mitra.error,
        onRetry: mitra.refresh,
        child: (_) => _lists(),
      ),
      actions: [
        AppButton(
          label: mitra.loading ? 'Memuat…' : 'Muat ulang',
          loading: mitra.loading,
          onPressed: mitra.refresh,
        ),
        const HelpButton(),
      ],
    ),
  );

  Widget _lists() {
    final waiting = mitra.withStatus(OrderStatus.menunggu);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (waiting.isEmpty)
          const SoftPanel(
            title: 'Belum ada pesanan baru',
            note: 'Pesanan yang menunggu jawaban Anda akan muncul di sini.',
          ),
        for (final o in waiting) OrderTile(o),
        for (final (title, orders) in [
          ('Dibatalkan pelanggan', mitra.withStatus(OrderStatus.dibatalkan)),
          ('Sudah ditolak', mitra.withStatus(OrderStatus.ditolak)),
        ])
          if (orders.isNotEmpty) ...[
            const SizedBox(height: 12),
            SectionTitle(title),
            for (final o in orders) OrderTile(o),
          ],
      ],
    );
  }
}
