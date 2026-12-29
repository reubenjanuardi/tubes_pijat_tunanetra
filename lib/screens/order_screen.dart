import 'package:flutter/material.dart';

import '../api.dart';
import '../mitra.dart';
import '../settings.dart';
import '../widgets.dart';

/// Detail satu pesanan. Tombolnya mengikuti status pesanan.
class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key, required this.id});

  final int id;

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  Order? _order;
  String? _loadError;
  String? _actionError;

  /// Hasil aksi terakhir, misalnya "Pesanan diterima".
  String? _result;
  bool _busy = false;
  bool _confirmDelete = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final order = await fetchOrder(widget.id);
      if (mounted) setState(() => _order = order);
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e.message);
    }
  }

  /// Jalankan aksi ke server. Selama berjalan, ketukan lain diabaikan.
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _actionError = null;
      _result = null;
    });
    try {
      await action();
    } on ApiException catch (e) {
      if (mounted) setState(() => _actionError = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _change(OrderStatus status, String result) => _run(() async {
    final updated = await mitra.changeStatus(_order!, status);
    if (status == OrderStatus.ditolak) {
      settings.vibrateRejected();
    } else {
      settings.vibrateAccepted();
    }
    if (!mounted) return;
    setState(() {
      _order = updated;
      _result = result;
    });
  });

  Future<void> _delete() => _run(() async {
    await mitra.remove(_order!);
    if (mounted) Navigator.of(context).pop();
  });

  void _openSchedule() =>
      Navigator.of(context)
          .pushNamedAndRemoveUntil('/home', (_) => false, arguments: 1);

  @override
  Widget build(BuildContext context) {
    final order = _order;
    return KeyedSubtree(
      // Key per status: hasilnya tampil dari atas, tidak mewarisi posisi gulir.
      key: ValueKey(order?.status),
      child: AppScreen(
        title: switch (order?.status) {
          OrderStatus.diterima => 'Pesanan diterima',
          OrderStatus.ditolak => 'Pesanan ditolak',
          OrderStatus.selesai => 'Pesanan selesai',
          _ => 'Detail pesanan',
        },
        subtitle: order?.title,
        body: DataView(
          loaded: order != null,
          error: _loadError,
          onRetry: _load,
          child: (_) => _detail(order!),
        ),
        actions: [
          if (_actionError != null) Notice(_actionError!, error: true),
          if (order != null) ..._actions(order),
          const HelpButton(),
        ],
      ),
    );
  }

  Widget _detail(Order order) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 24,
    children: [
      if (_result != null) Notice(_result!, live: settings.voice),
      BigFact(label: 'Penghasilan Anda', value: rupiah(order.income), size: 44),
      Column(
        children: [
          LedgerRow('Jadwal', dayAndClock(order.scheduledAt)),
          LedgerRow('Pemesan', order.customerName),
          LedgerRow('Alamat', order.address ?? '-'),
          LedgerRow('Harga pelanggan', rupiah(order.price)),
        ],
      ),
    ],
  );

  List<Widget> _actions(Order order) => switch (order.status) {
    OrderStatus.menunggu => [
      AppButton(
        label: _busy ? 'Memproses…' : 'Terima pesanan',
        loading: _busy,
        onPressed: () => _change(
          OrderStatus.diterima,
          'Pesanan diterima dan masuk ke jadwal Anda.',
        ),
      ),
      AppButton(
        label: 'Tolak pesanan',
        style: AppButtonStyle.secondary,
        onPressed: () => _change(OrderStatus.ditolak, 'Pesanan ditolak.'),
      ),
    ],
    OrderStatus.diterima => [
      AppButton(label: 'Lihat jadwal', onPressed: _openSchedule),
      AppButton(
        label: _busy ? 'Memproses…' : 'Tandai selesai',
        style: AppButtonStyle.secondary,
        loading: _busy,
        onPressed: () => _change(
          OrderStatus.selesai,
          'Pesanan selesai dan masuk ke pendapatan Anda.',
        ),
      ),
    ],
    OrderStatus.ditolak when _confirmDelete => [
      const Notice(
        'Hapus pesanan ini? Pesanan yang dihapus tidak bisa dikembalikan.',
        live: true,
      ),
      AppButton(
        label: _busy ? 'Menghapus…' : 'Ya, hapus',
        loading: _busy,
        onPressed: _delete,
      ),
      AppButton(
        label: 'Batal',
        style: AppButtonStyle.secondary,
        onPressed: () => setState(() => _confirmDelete = false),
      ),
    ],
    OrderStatus.ditolak => [
      AppButton(
        label: 'Hapus pesanan',
        style: AppButtonStyle.secondary,
        onPressed: () => setState(() => _confirmDelete = true),
      ),
    ],
    OrderStatus.selesai => const [],
  };
}
