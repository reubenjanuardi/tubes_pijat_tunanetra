import 'package:flutter/material.dart';

import '../api.dart';
import '../customer.dart';
import '../tab_shell.dart';
import '../theme.dart';
import '../widgets.dart';
import 'booking_form_tab.dart';
import 'bookings_tab.dart';

/// Ruang pelanggan setelah login: Beranda, Pesanan, Riwayat dan Profil.
class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  late int _tab = widget.initialTab;

  /// Disimpan di sini supaya pilihannya bertahan saat pindah tab.
  BookingDraft _draft = const BookingDraft();

  @override
  void initState() {
    super.initState();
    // Setelah frame pertama: refresh memberi tahu widget lain.
    WidgetsBinding.instance.addPostFrameCallback((_) => customer.refresh());
  }

  void _goTo(int i) {
    setState(() => _tab = i);
    // Status pesanan diubah terapis, jadi ambil yang terbaru.
    if (i == 1 || i == 2) customer.refresh();
  }

  /// Lanjut ke [route]. Alamat ditanyakan dulu bila belum pernah diisi.
  Future<void> _continueTo(String route) async {
    final nav = Navigator.of(context);
    if (customer.address == null) {
      final saved = await nav.pushNamed('/pelanggan/alamat');
      if (saved != true || !mounted) return;
    }
    nav.pushNamed(route, arguments: _draft);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: customer,
    builder: (context, _) => TabShell(
      tabs: const [
        ('Beranda', 'house'),
        ('Pesanan', 'clipboard_list'),
        ('Riwayat', 'history'),
        ('Profil', 'user'),
      ],
      index: _tab,
      onTap: _goTo,
      page: (wide) => switch (_tab) {
        0 => TabPage(
          title: 'Halo, ${firstName(session, fallback: 'Pelanggan')}',
          subtitle: 'Terapis datang ke alamat Anda',
          header: customer.loaded ? const _AddressTile() : null,
          body: _data(
            (_) => BookingFormTab(
              wide: wide,
              draft: _draft,
              onChanged: (draft) => setState(() => _draft = draft),
              onBookNow: () => _continueTo('/pelanggan/konfirmasi'),
              onSchedule: () => _continueTo('/pelanggan/jadwal'),
            ),
          ),
        ),
        1 => TabPage(
          title: 'Pesanan',
          subtitle: 'Yang sedang berjalan',
          body: _data((_) => ActiveBookingsTab(onBook: () => _goTo(0))),
        ),
        2 => TabPage(
          title: 'Riwayat',
          subtitle: 'Yang sudah selesai atau batal',
          body: _data((_) => const HistoryTab()),
        ),
        _ => TabPage(title: 'Profil', body: _profil()),
      },
    ),
  );

  Widget _data(WidgetBuilder child) => DataView(
    loaded: customer.loaded,
    error: customer.error,
    onRetry: customer.refresh,
    child: child,
  );

  Widget _profil() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 24,
    children: [
      Column(
        children: [
          LedgerRow('Nama', session?.fullName ?? 'Pelanggan'),
          LedgerRow('Email', session?.email ?? '-'),
          if (customer.loaded)
            LedgerRow('Alamat', customer.address ?? 'Belum diisi'),
        ],
      ),
      NarrowBox(
        child: Column(
          spacing: 12,
          children: [
            if (customer.loaded)
              AppButton(
                label: customer.address == null ? 'Isi alamat' : 'Ubah alamat',
                style: AppButtonStyle.secondary,
                onPressed: () =>
                    Navigator.of(context).pushNamed('/pelanggan/alamat'),
              ),
            AppButton(
              label: 'Keluar',
              style: AppButtonStyle.secondary,
              onPressed: () => signOut(context),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Alamat kunjungan di header beranda. Ketuk untuk mengubahnya.
class _AddressTile extends StatelessWidget {
  const _AddressTile();

  @override
  Widget build(BuildContext context) {
    final address = customer.address;
    return Tappable(
      color: AppColors.header,
      borderColor: AppColors.plum300,
      focusColor: Colors.white,
      radius: AppRadius.card,
      onTap: () => Navigator.of(context).pushNamed('/pelanggan/alamat'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          spacing: 16,
          children: [
            const AppIcon('map_pin', 32, AppColors.kunyit),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    address == null ? 'Alamat belum diisi' : 'Alamat kunjungan',
                    style: appText(16, color: AppColors.plum100),
                  ),
                  if (address != null)
                    Text(
                      address,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: appText(
                        17,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  Text(
                    address == null ? 'Isi alamat' : 'Ubah alamat',
                    style: appText(
                      16,
                      weight: FontWeight.w700,
                      color: AppColors.kunyit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
