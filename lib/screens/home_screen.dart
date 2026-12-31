import 'package:flutter/material.dart';

import '../api.dart';
import '../mitra.dart';
import '../tab_shell.dart';
import '../theme.dart';
import '../widgets.dart';
import 'income_tab.dart';
import 'schedule_tab.dart';

/// Ruang kerja mitra setelah login: Beranda, Jadwal, Pendapatan dan Profil.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialTab = 0, this.initialDay = 0});

  final int initialTab;

  /// Hari yang dibuka di tab Jadwal, dihitung dari hari ini.
  final int initialDay;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _tab = widget.initialTab;
  late int _day = widget.initialDay;
  String? _onlineError;

  @override
  void initState() {
    super.initState();
    // Setelah frame pertama: refresh memberi tahu widget lain.
    WidgetsBinding.instance.addPostFrameCallback((_) => mitra.refresh());
  }

  void _goTo(int i) {
    setState(() {
      _tab = i;
      _day = 0;
    });
    // Pelanggan bisa memesan atau membatalkan kapan saja.
    if (i != 3) mitra.refresh();
  }

  Future<void> _toggleOnline() async {
    setState(() => _onlineError = null);
    try {
      await mitra.toggleOnline();
    } on ApiException catch (e) {
      if (mounted) setState(() => _onlineError = e.message);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: mitra,
    builder: (context, _) => TabShell(
      tabs: const [
        ('Beranda', 'house'),
        ('Jadwal', 'calendar_days'),
        ('Pendapatan', 'wallet'),
        ('Profil', 'user'),
      ],
      index: _tab,
      onTap: _goTo,
      page: (wide) => switch (_tab) {
        0 => TabPage(
          title: 'Halo, ${firstName(session, fallback: 'Mitra')}',
          subtitle: 'Ruang kerja terapis',
          // Status sebenarnya belum diketahui sebelum datanya dimuat.
          header: mitra.loaded
              ? _OnlineToggle(online: mitra.online, onTap: _toggleOnline)
              : null,
          body: _data((_) => _beranda(wide)),
        ),
        1 => TabPage(
          title: 'Jadwal',
          body: _data((_) => ScheduleTab(initialDay: _day)),
        ),
        2 => TabPage(
          title: 'Pendapatan',
          subtitle: 'Total ${monthName(DateTime.now())}',
          header: mitra.loaded
              ? DisplayTitle(
                  rupiah(totalIncome(mitra.doneSince(startOfMonth()))),
                  size: 44,
                  color: AppColors.kunyit,
                )
              : null,
          body: _data((_) => IncomeTab(wide: wide)),
        ),
        _ => TabPage(title: 'Profil', body: _profil()),
      },
    ),
  );

  Widget _data(WidgetBuilder child) => DataView(
    loaded: mitra.loaded,
    error: mitra.error,
    onRetry: mitra.refresh,
    child: child,
  );

  Widget _beranda(bool wide) {
    final waiting = mitra
        .withStatus(OrderStatus.menunggu)
        .where((o) => !o.overdue)
        .length;
    final next = mitra.accepted.firstOrNull;
    // Jangan sampai mitra berangkat ke pesanan yang sudah batal.
    final cancelled = mitra
        .withStatus(OrderStatus.dibatalkan)
        .where((o) => !o.overdue);
    final jadwal = next == null
        ? const SoftPanel(
            title: 'Belum ada jadwal',
            note: 'Pesanan yang Anda terima akan muncul di sini.',
          )
        : BigFact(
            label: next.overdue
                ? 'Belum ditandai selesai'
                : 'Jadwal berikutnya',
            value: clock(next.scheduledAt),
            title: next.title,
            note: '${next.customerName}, ${dayAndClock(next.scheduledAt)}',
          );
    final ringkasan = Column(
      children: [
        LedgerRow('Jadwal hari ini', '${mitra.scheduleOn(0).length}'),
        LedgerRow(
          'Pendapatan hari ini',
          rupiah(totalIncome(mitra.doneSince(dayFromNow(0)))),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        if (_onlineError != null) Notice(_onlineError!, error: true),
        for (final o in cancelled)
          Notice(
            '${o.customerName} membatalkan ${o.title}, '
            '${dayAndClock(o.scheduledAt)}.',
          ),
        NarrowBox(
          child: AppButton(
            label: waiting == 0
                ? 'Cek pesanan masuk'
                : 'Cek pesanan masuk, $waiting baru',
            onPressed: () => Navigator.of(context).pushNamed('/mitra/pesanan'),
          ),
        ),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 40,
            children: [
              Expanded(child: jadwal),
              Expanded(child: ringkasan),
            ],
          )
        else ...[
          jadwal,
          ringkasan,
        ],
        const NarrowBox(
          child: Column(
            spacing: 12,
            children: [HelpButton(), _AccessibilityButton()],
          ),
        ),
      ],
    );
  }

  Widget _profil() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 24,
    children: [
      Column(
        children: [
          LedgerRow('Nama', session?.fullName ?? 'Mitra'),
          LedgerRow('Email', session?.email ?? '-'),
        ],
      ),
      NarrowBox(
        child: Column(
          spacing: 12,
          children: [
            const _AccessibilityButton(),
            AppButton(
              label: 'Kelola pendamping',
              style: AppButtonStyle.secondary,
              onPressed: () =>
                  Navigator.of(context).pushNamed('/mitra/pendamping'),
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

class _AccessibilityButton extends StatelessWidget {
  const _AccessibilityButton();

  @override
  Widget build(BuildContext context) => AppButton(
    label: 'Pengaturan aksesibilitas',
    style: AppButtonStyle.secondary,
    onPressed: () => Navigator.of(context).pushNamed('/mitra/aksesibilitas'),
  );
}

/// Elemen paling penting di beranda: kunyit penuh saat online, garis saja saat
/// offline. Bedanya di bentuk, ikon dan teks, tidak hanya warna.
class _OnlineToggle extends StatelessWidget {
  const _OnlineToggle({required this.online, required this.onTap});

  final bool online;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = online ? AppColors.onKunyit : Colors.white;
    final keterangan = online
        ? 'Anda siap menerima pesanan.'
        : 'Anda tidak menerima pesanan baru.';
    return Tappable(
      semanticLabel: '${online ? 'Online' : 'Offline'}. $keterangan',
      toggled: online,
      color: online ? AppColors.kunyit : AppColors.header,
      borderColor: online ? null : AppColors.plum300,
      focusColor: Colors.white,
      radius: AppRadius.card,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          spacing: 16,
          children: [
            AppIcon(online ? 'circle_check' : 'circle_minus', 36, fg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DisplayTitle(
                    online ? 'Online' : 'Offline',
                    size: 28,
                    color: fg,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    keterangan,
                    style: appText(16, weight: FontWeight.w500, color: fg),
                  ),
                  Text(
                    online ? 'Ketuk untuk offline' : 'Ketuk untuk online',
                    style: appText(16, weight: FontWeight.w700, color: fg),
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
