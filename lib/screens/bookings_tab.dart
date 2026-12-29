import 'package:flutter/material.dart';

import '../customer.dart';
import '../mitra.dart';
import '../theme.dart';
import '../widgets.dart';

/// Isi tab Pesanan: yang masih berjalan.
class ActiveBookingsTab extends StatelessWidget {
  const ActiveBookingsTab({super.key, required this.onBook});

  /// Kembali ke Beranda untuk memesan.
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final bookings = customer.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        if (bookings.isEmpty)
          const SoftPanel(
            title: 'Belum ada pesanan',
            note: 'Pesanan yang sedang berjalan akan muncul di sini.',
          ),
        for (final b in bookings) BookingTile(b),
        const SizedBox(height: 4),
        NarrowBox(
          child: Column(
            spacing: 12,
            children: [
              if (bookings.isEmpty)
                AppButton(label: 'Pesan pijat', onPressed: onBook),
              AppButton(
                label: customer.loading ? 'Memuat…' : 'Muat ulang',
                style: AppButtonStyle.secondary,
                loading: customer.loading,
                onPressed: customer.refresh,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Isi tab Riwayat: selesai, ditolak atau dibatalkan, terbaru lebih dulu.
class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final bookings = customer.history;
    if (bookings.isEmpty) {
      return const SoftPanel(
        title: 'Belum ada riwayat',
        note: 'Pesanan yang selesai atau batal akan muncul di sini.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        for (final b in bookings) BookingTile(b),
        Text(
          'Total sudah termasuk biaya layanan.',
          style: appText(16, color: AppColors.inkMuted),
        ),
      ],
    );
  }
}

/// Teks dan ikon status, dari sudut pandang pelanggan.
(String, IconData) bookingStatus(Booking b) => switch (b.status) {
  OrderStatus.menunggu when b.overdue => ('Tidak dijawab', Icons.schedule),
  OrderStatus.menunggu => ('Menunggu jawaban terapis', Icons.schedule),
  OrderStatus.diterima when b.overdue => (
    'Jadwalnya sudah lewat',
    Icons.schedule,
  ),
  OrderStatus.diterima => ('Diterima terapis', Icons.event_available),
  OrderStatus.perjalanan => ('Terapis di perjalanan', Icons.directions_walk),
  OrderStatus.selesai => ('Selesai', Icons.check_circle),
  OrderStatus.ditolak => ('Ditolak terapis', Icons.cancel_outlined),
  OrderStatus.dibatalkan => ('Anda batalkan', Icons.cancel_outlined),
};

/// Satu pesanan di daftar. Ketuk untuk membuka detailnya.
class BookingTile extends StatelessWidget {
  const BookingTile(this.booking, {super.key});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final (status, icon) = bookingStatus(booking);
    return Tappable(
      color: AppColors.surface,
      borderColor: AppColors.line,
      radius: AppRadius.card,
      onTap: () =>
          Navigator.of(context)
              .pushNamed('/pelanggan/pesanan', arguments: booking.id),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Row(
              spacing: 8,
              children: [
                Icon(icon, color: AppColors.plum),
                Expanded(
                  child: Text(
                    status,
                    style: appText(
                      16,
                      weight: FontWeight.w700,
                      color: AppColors.plum,
                    ),
                  ),
                ),
              ],
            ),
            Text(booking.title, style: appText(20, weight: FontWeight.w700)),
            Text(
              '${dayAndClock(booking.scheduledAt)}\n'
              '${booking.mitraName}, ${rupiah(booking.total)}',
              style: appText(17, color: AppColors.inkMuted),
            ),
            Text(
              booking.status == OrderStatus.selesai && booking.rating == null
                  ? 'Lihat dan beri ulasan'
                  : 'Lihat detail',
              style: appText(
                16,
                weight: FontWeight.w700,
                color: AppColors.plum,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
