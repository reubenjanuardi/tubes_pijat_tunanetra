import 'package:flutter/material.dart';

import '../api.dart';
import '../customer.dart';
import '../mitra.dart';
import '../theme.dart';
import '../widgets.dart';

/// Periksa pesanan dan pilih cara bayar, lalu kirim.
class BookingConfirmScreen extends StatefulWidget {
  const BookingConfirmScreen({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<BookingConfirmScreen> createState() => _BookingConfirmScreenState();
}

class _BookingConfirmScreenState extends State<BookingConfirmScreen> {
  /// Disimpan di sini: datanya hilang lebih dulu dari layar ini saat sesi habis.
  late final Catalog _catalog = customer.catalog!;
  PaymentMethod _payment = PaymentMethod.tunai;
  bool _loading = false;
  String? _error;

  Future<void> _send() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final booking = await customer.book(widget.draft, _payment);
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/pelanggan/pesanan',
        ModalRoute.withName('/home'),
        arguments: booking.id,
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeSchedule() {
    if (_loading) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/pelanggan/jadwal',
      ModalRoute.withName('/home'),
      arguments: widget.draft,
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final price = _catalog.priceOf(draft);
    final time = draft.scheduledAt;
    // Selama mengirim, tetap di sini. Kalau tidak, pesanannya bisa terkirim tanpa
    // pelanggan tahu.
    return PopScope(
      canPop: !_loading,
      child: AppScreen(
        title: 'Konfirmasi dan bayar',
        subtitle: draft.title,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            BigFact(
              label: 'Total',
              value: rupiah(price + _catalog.serviceFee),
              size: 44,
            ),
            Column(
              children: [
                LedgerRow(
                  'Waktu',
                  time == null ? 'Sekarang' : dayAndClock(time),
                ),
                LedgerRow('Terapis', draft.gender?.label ?? 'Bebas'),
                LedgerRow('Alamat', customer.address ?? '-'),
                LedgerRow('Harga layanan', rupiah(price)),
                LedgerRow('Biaya layanan', rupiah(_catalog.serviceFee)),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                const SectionTitle('Cara bayar'),
                for (final method in PaymentMethod.values)
                  _PaymentTile(
                    method: method,
                    selected: method == _payment,
                    onTap: () => setState(() => _payment = method),
                  ),
                if (_payment != PaymentMethod.tunai)
                  // Harus jelas: jangan sampai pelanggan mengira sudah membayar.
                  Notice(
                    'Pembayaran ${_payment.label.toLowerCase()} masih simulasi. '
                    'Tidak ada uang yang ditarik.',
                    key: ValueKey(_payment),
                    live: true,
                  ),
              ],
            ),
          ],
        ),
        actions: [
          if (_error != null) Notice(_error!, error: true),
          AppButton(
            label: _loading ? 'Mengirim…' : 'Kirim pesanan',
            loading: _loading,
            onPressed: _send,
          ),
          AppButton(
            label: time == null ? 'Pilih jadwal lain' : 'Ganti jadwal',
            style: AppButtonStyle.secondary,
            onPressed: _changeSchedule,
          ),
        ],
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onPlum : AppColors.ink;
    return Tappable(
      semanticLabel: '${method.label}. ${method.note}',
      selected: selected,
      color: selected ? AppColors.plum : AppColors.surface,
      borderColor: selected ? null : AppColors.line,
      focusColor: selected ? AppColors.focusOnPlum : AppColors.ink,
      radius: AppRadius.card,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    method.label,
                    style: appText(18, weight: FontWeight.w700, color: fg),
                  ),
                  Text(
                    method.note,
                    style: appText(
                      16,
                      color: selected ? AppColors.onPlum : AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? fg : AppColors.line,
            ),
          ],
        ),
      ),
    );
  }
}
