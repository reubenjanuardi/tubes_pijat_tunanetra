import 'dart:async';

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
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _load();
    // Pelanggan bisa membatalkan selagi layar ini terbuka. Tombol yang menunggu
    // jam tertentu juga ikut muncul.
    _timer = Timer.periodic(orderPollInterval, (_) {
      if (_order != null && !_busy) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  /// [silent]: pengecekan berkala, atau setelah aksi gagal. Kegagalannya tidak
  /// ditampilkan, karena data terakhir masih ada.
  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loadError = null);
    final before = _order;
    try {
      final order = await mitra.reload(widget.id);
      // Jawaban yang diminta sebelum aksi pengguna sudah basi.
      if (!mounted || !identical(before, _order)) return;
      setState(() {
        if (before != null && order.status != before.status) {
          // Diubah dari luar layar ini, jadi pesan sebelumnya sudah basi.
          _actionError = null;
          _result = order.status == OrderStatus.dibatalkan
              ? 'Pelanggan membatalkan pesanan ini.'
              : null;
        }
        _order = order;
      });
    } on ApiException catch (e) {
      if (mounted && !silent) setState(() => _loadError = e.message);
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
      // Sering gagal karena pelanggan baru saja membatalkan. Ambil status
      // terbaru supaya tombolnya ikut sesuai.
      await _load(silent: true);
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
    if (mounted) closeScreen(context);
  });

  /// Buka tab Jadwal di hari pesanan ini. Yang terlambat ada di hari ini.
  void _openSchedule() => Navigator.of(context).pushNamedAndRemoveUntil(
    '/home',
    (_) => false,
    arguments: (
      1,
      daysFromToday(_order!.scheduledAt).clamp(0, scheduleDays - 1),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final order = _order;
    return KeyedSubtree(
      // Key per status: hasilnya tampil dari atas, tidak mewarisi posisi gulir.
      key: ValueKey(order?.status),
      child: AppScreen(
        title: switch (order?.status) {
          OrderStatus.diterima => 'Pesanan diterima',
          OrderStatus.perjalanan => 'Dalam perjalanan',
          OrderStatus.ditolak => 'Pesanan ditolak',
          OrderStatus.dibatalkan => 'Dibatalkan pelanggan',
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
          if (order?.status case OrderStatus.diterima || OrderStatus.perjalanan)
            const HelpButton(),
        ],
      ),
    );
  }

  Widget _detail(Order order) {
    // Pesanan yang batal tidak dibayar dan tidak menghasilkan apa-apa.
    final billed =
        order.status != OrderStatus.ditolak &&
        order.status != OrderStatus.dibatalkan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        if (_result != null) Notice(_result!, live: settings.voice),
        ?switch (order.status) {
          OrderStatus.menunggu when order.overdue => const Notice(
            'Jadwal pesanan ini sudah lewat, jadi tidak bisa diterima lagi. Tolak '
            'untuk membersihkan daftar Anda.',
          ),
          OrderStatus.diterima when !order.canDepart => const Notice(
            'Tombol berangkat muncul 3 jam sebelum jadwal.',
          ),
          OrderStatus.perjalanan when !order.canFinish => const Notice(
            'Tombol selesai muncul setelah jadwalnya mulai.',
          ),
          _ => null,
        },
        if (billed)
          BigFact(
            label: 'Penghasilan Anda',
            value: rupiah(order.income),
            size: 44,
          ),
        Column(
          children: [
            LedgerRow('Jadwal', dayAndClock(order.scheduledAt)),
            LedgerRow('Pemesan', order.customerName),
            LedgerRow('Alamat', order.address ?? '-'),
            if (billed) ...[
              LedgerRow('Dibayar pelanggan', rupiah(order.total)),
              LedgerRow(
                'Cara bayar',
                order.payment == PaymentMethod.tunai
                    ? 'Tunai ke Anda'
                    : order.payment.label,
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// Tombolnya memakai key: saat tombol baru muncul karena jamnya tiba, fokus tidak
  /// boleh berpindah ke tombol itu.
  List<Widget> _actions(Order order) => switch (order.status) {
    OrderStatus.menunggu => [
      if (!order.overdue)
        AppButton(
          key: const ValueKey('terima'),
          label: _busy ? 'Memproses…' : 'Terima pesanan',
          loading: _busy,
          onPressed: () => _change(
            OrderStatus.diterima,
            'Pesanan diterima dan masuk ke jadwal Anda.',
          ),
        ),
      AppButton(
        key: const ValueKey('tolak'),
        label: 'Tolak pesanan',
        style: AppButtonStyle.secondary,
        onPressed: () => _change(OrderStatus.ditolak, 'Pesanan ditolak.'),
      ),
    ],
    OrderStatus.diterima => [
      if (order.canDepart)
        AppButton(
          key: const ValueKey('berangkat'),
          label: _busy ? 'Memproses…' : 'Berangkat sekarang',
          loading: _busy,
          onPressed: () => _change(
            OrderStatus.perjalanan,
            'Pelanggan bisa melihat di aplikasinya bahwa Anda sudah berangkat.',
          ),
        ),
      AppButton(
        key: const ValueKey('jadwal'),
        label: 'Lihat jadwal',
        style: order.canDepart
            ? AppButtonStyle.secondary
            : AppButtonStyle.primary,
        onPressed: _openSchedule,
      ),
    ],
    OrderStatus.perjalanan => [
      if (order.canFinish)
        AppButton(
          key: const ValueKey('selesai'),
          label: _busy ? 'Memproses…' : 'Tandai selesai',
          loading: _busy,
          onPressed: () => _change(
            OrderStatus.selesai,
            'Pesanan selesai dan masuk ke pendapatan Anda.',
          ),
        ),
      AppButton(
        key: const ValueKey('jadwal'),
        label: 'Lihat jadwal',
        style: order.canFinish
            ? AppButtonStyle.secondary
            : AppButtonStyle.primary,
        onPressed: _openSchedule,
      ),
    ],
    OrderStatus.ditolak || OrderStatus.dibatalkan when _confirmDelete => [
      const Notice(
        'Hapus pesanan ini dari daftar Anda? Tidak bisa dikembalikan.',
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
    OrderStatus.ditolak || OrderStatus.dibatalkan => [
      AppButton(
        label: 'Hapus pesanan',
        style: AppButtonStyle.secondary,
        onPressed: () => setState(() => _confirmDelete = true),
      ),
    ],
    OrderStatus.selesai => const [],
  };
}
