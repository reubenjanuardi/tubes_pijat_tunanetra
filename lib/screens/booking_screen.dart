import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../customer.dart';
import '../mitra.dart';
import '../theme.dart';
import '../widgets.dart';

/// Pantau satu pesanan. Statusnya diperbarui sendiri selama masih berjalan.
class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.id});

  final int id;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  Booking? _booking;
  String? _loadError;
  String? _actionError;
  bool _busy = false;
  bool _confirmCancel = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(orderPollInterval, (_) {
      if (_booking?.active ?? false) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  /// [silent]: pengecekan berkala. Kegagalannya tidak ditampilkan, karena data
  /// terakhir masih ada dan dicoba lagi sebentar lagi.
  Future<void> _load({bool silent = false}) async {
    if (_busy) return;
    if (!silent) setState(() => _loadError = null);
    final before = _booking;
    try {
      final booking = await customer.reload(widget.id);
      // Jawaban yang diminta sebelum aksi pengguna sudah basi.
      if (!mounted || _busy || !identical(before, _booking)) return;
      setState(() {
        if (booking.status != before?.status) _actionError = null;
        _booking = booking;
      });
    } on ApiException catch (e) {
      if (mounted && !silent) setState(() => _loadError = e.message);
    }
  }

  Future<void> _cancel() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      final booking = await customer.cancel(widget.id);
      if (!mounted) return;
      setState(() {
        _booking = booking;
        _actionError = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _actionError = e.message);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _confirmCancel = false;
        });
      }
    }
    // Gagal biasanya karena terapis lebih dulu mengubah statusnya.
    if (_actionError case final error? when mounted) {
      await _load(silent: true);
      // Alasannya tetap berlaku, kecuali ternyata sudah batal.
      if (mounted && !_busy && _booking!.active) {
        setState(() => _actionError = error);
      }
    }
  }

  Future<void> _review() async {
    final reviewed = await Navigator.of(context)
        .pushNamed('/pelanggan/ulasan', arguments: _booking);
    if (!mounted) return;
    if (reviewed is Booking) {
      setState(() => _booking = reviewed);
    } else {
      // Ulasannya bisa saja tersimpan walaupun jawabannya tidak sampai.
      await _load(silent: true);
    }
  }

  void _bookAgain() =>
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);

  @override
  Widget build(BuildContext context) {
    final booking = _booking;
    return KeyedSubtree(
      // Key per status: perubahannya tampil dari atas dan dibacakan.
      key: ValueKey((booking?.status, booking?.rating)),
      child: AppScreen(
        title: switch (booking?.status) {
          null => 'Detail pesanan',
          OrderStatus.menunggu => 'Menunggu terapis',
          OrderStatus.diterima => 'Pesanan diterima',
          OrderStatus.perjalanan => 'Terapis di perjalanan',
          OrderStatus.selesai => 'Pesanan selesai',
          OrderStatus.ditolak => 'Pesanan ditolak',
          OrderStatus.dibatalkan => 'Pesanan dibatalkan',
        },
        subtitle: booking?.title,
        body: DataView(
          loaded: booking != null,
          error: _loadError,
          onRetry: _load,
          child: (_) => _detail(booking!),
        ),
        actions: [
          if (_actionError != null) Notice(_actionError!, error: true),
          if (booking != null) ..._actions(booking),
        ],
      ),
    );
  }

  static String _explain(Booking b) => switch (b.status) {
    OrderStatus.menunggu when b.overdue =>
      'Terapis belum menjawab sampai jadwalnya lewat. Batalkan, lalu pesan '
          'lagi.',
    OrderStatus.menunggu =>
      'Pesanan sudah diteruskan ke ${b.mitraName}. Halaman ini diperbarui '
          'sendiri.',
    OrderStatus.diterima when b.overdue =>
      'Jadwalnya sudah lewat dan terapis belum berangkat. Batalkan, lalu pesan '
          'lagi.',
    OrderStatus.diterima => '${b.mitraName} akan datang sesuai jadwal.',
    OrderStatus.perjalanan => '${b.mitraName} sedang menuju alamat Anda.',
    OrderStatus.selesai when b.rating == null =>
      'Sesi sudah selesai. Anda bisa memberi ulasan untuk ${b.mitraName}.',
    OrderStatus.selesai =>
      'Terima kasih. Anda memberi ${b.rating} dari 5 bintang.',
    OrderStatus.ditolak =>
      '${b.mitraName} tidak bisa datang di jam itu. Pesan lagi, dan kami '
          'carikan terapis lain.',
    OrderStatus.dibatalkan => 'Anda membatalkan pesanan ini. Tidak ada biaya.',
  };

  Widget _detail(Booking b) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 24,
    children: [
      Notice(_explain(b), live: true),
      BigFact(
        label: 'Jadwal',
        value: clock(b.scheduledAt),
        note: DayPicker.longName(daysFromToday(b.scheduledAt)),
      ),
      if (b.active) _Steps(b.status),
      SoftPanel(
        title: b.mitraName,
        note: switch ((b.mitraRating, b.mitraReviewCount)) {
          (final rating?, final count?) =>
            'Nilai ${rating.toStringAsFixed(1).replaceFirst('.', ',')} dari 5, '
                '$count ulasan',
          _ => 'Belum ada ulasan',
        },
      ),
      Column(
        children: [
          LedgerRow('Alamat', b.address),
          LedgerRow('Harga layanan', rupiah(b.price)),
          LedgerRow('Biaya layanan', rupiah(b.serviceFee)),
          LedgerRow('Total', rupiah(b.total)),
          LedgerRow('Cara bayar', b.payment.label),
        ],
      ),
    ],
  );

  List<Widget> _actions(Booking b) => switch (b.status) {
    OrderStatus.menunggu || OrderStatus.diterima when _confirmCancel => [
      const Notice('Batalkan pesanan ini? Tidak ada biaya.', live: true),
      AppButton(
        label: _busy ? 'Membatalkan…' : 'Ya, batalkan',
        loading: _busy,
        onPressed: _cancel,
      ),
      AppButton(
        label: 'Tidak jadi',
        style: AppButtonStyle.secondary,
        onPressed: () => setState(() => _confirmCancel = false),
      ),
    ],
    OrderStatus.menunggu || OrderStatus.diterima => [
      AppButton(
        label: 'Batalkan pesanan',
        style: AppButtonStyle.secondary,
        onPressed: () => setState(() => _confirmCancel = true),
      ),
    ],
    OrderStatus.selesai when b.rating == null => [
      AppButton(label: 'Beri ulasan', onPressed: _review),
    ],
    OrderStatus.ditolak || OrderStatus.dibatalkan => [
      AppButton(label: 'Pesan lagi', onPressed: _bookAgain),
    ],
    OrderStatus.perjalanan || OrderStatus.selesai => const [],
  };
}

/// Urutan perjalanan pesanan. Yang sudah lewat memakai centang, yang belum
/// memakai lingkaran kosong.
class _Steps extends StatelessWidget {
  const _Steps(this.status);
  final OrderStatus status;

  static const _labels = {
    OrderStatus.menunggu: 'Pesanan dikirim',
    OrderStatus.diterima: 'Diterima terapis',
    OrderStatus.perjalanan: 'Terapis di perjalanan',
    OrderStatus.selesai: 'Selesai',
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      for (final MapEntry(key: step, value: label) in _labels.entries)
        Semantics(
          label: '$label, ${step.index <= status.index ? 'sudah' : 'belum'}',
          excludeSemantics: true,
          child: Row(
            spacing: 12,
            children: [
              Icon(
                step.index <= status.index
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: step.index <= status.index
                    ? AppColors.plum
                    : AppColors.line,
              ),
              Expanded(
                child: Text(
                  label,
                  style: appText(
                    17,
                    weight: step == status ? FontWeight.w700 : FontWeight.w400,
                    color: step.index <= status.index
                        ? AppColors.ink
                        : AppColors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
