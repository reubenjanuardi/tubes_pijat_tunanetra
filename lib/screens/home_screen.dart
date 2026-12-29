import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

/// Beranda mitra setelah login: status online, jadwal berikutnya, ringkasan.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

const _tabs = [
  ('Beranda', 'house'),
  ('Jadwal', 'calendar_days'),
  ('Pendapatan', 'wallet'),
  ('Profil', 'user'),
];

const _contentWidth = 880.0;

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  // shortcut: status online hanya di perangkat; kirim ke server saat endpoint
  // status_ketersediaan tersedia.
  bool _online = true;

  void _goTo(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: PlumStatusBar(
      child: Builder(
        builder: (context) {
          final wide = isTwoPane(context);
          final page = Expanded(
            // Key per tab: tiap tab mulai dari atas, tidak mewarisi posisi gulir.
            child: MediaQuery.removePadding(
              context: context,
              removeLeft: wide,
              child: FocusTraversalGroup(
                child: SingleChildScrollView(
                  key: ValueKey(_tab),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ..._pageContent(wide),
                      if (wide)
                        SizedBox(height: MediaQuery.paddingOf(context).bottom),
                    ],
                  ),
                ),
              ),
            ),
          );
          final nav = _Nav(index: _tab, onTap: _goTo, vertical: wide);
          return wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [nav, page],
                )
              : Column(children: [page, nav]);
        },
      ),
    ),
  );

  List<Widget> _pageContent(bool wide) {
    final maxWidth = wide ? _contentWidth : 560.0;
    Widget content(Widget child) => ContentColumn(
      maxWidth: maxWidth,
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: child,
    );
    switch (_tab) {
      case 0:
        return [
          PlumHeader(
            title: 'Halo, ${firstName(session, fallback: 'Mitra')}',
            subtitle: 'Ruang kerja terapis',
            maxWidth: maxWidth,
            child: _OnlineToggle(
              online: _online,
              onTap: () => setState(() => _online = !_online),
            ),
          ),
          content(_beranda(wide)),
        ];
      case 3:
        return [
          PlumHeader(title: 'Profil', maxWidth: maxWidth),
          content(_profil()),
        ];
      default:
        final nama = _tabs[_tab].$1;
        return [
          PlumHeader(title: nama, maxWidth: maxWidth),
          content(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$nama belum tersedia.',
                  style: appText(22, weight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'Halaman ini masih dibuat. Status online tetap bisa diatur dari Beranda.',
                  style: appText(17, color: AppColors.inkMuted),
                ),
                const SizedBox(height: 24),
                _narrow(
                  AppButton(
                    label: 'Kembali ke Beranda',
                    style: AppButtonStyle.secondary,
                    onPressed: () => _goTo(0),
                  ),
                ),
              ],
            ),
          ),
        ];
    }
  }

  Widget _beranda(bool wide) {
    // shortcut: angka & jadwal masih contoh dari Figma; ambil dari API mitra nanti.
    const jadwal = _NextAppointment(
      time: '14.00',
      service: 'Refleksi, 60 menit',
      place: 'Rani, Tebet',
    );
    const ringkasan = Column(
      children: [
        _LedgerRow('Pesanan hari ini', '3'),
        _LedgerRow('Rating', '4,9 dari 5'),
        _LedgerRow('Saldo', 'Rp240.000'),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        const Notice('Jadwal dan angka di bawah ini hanya contoh.'),
        if (wide)
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 40,
            children: [
              Expanded(child: jadwal),
              Expanded(child: ringkasan),
            ],
          )
        else ...const [jadwal, ringkasan],
        const _ComingSoon(title: 'Panggil pendamping', note: 'Belum tersedia'),
      ],
    );
  }

  Widget _profil() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 24,
    children: [
      Column(
        children: [
          _LedgerRow('Nama', session?.fullName ?? 'Mitra'),
          _LedgerRow('Email', session?.email ?? '-'),
        ],
      ),
      _narrow(
        AppButton(
          label: 'Keluar',
          style: AppButtonStyle.secondary,
          onPressed: () => signOut(context),
        ),
      ),
    ],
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
    final fg = online ? AppColors.ink : Colors.white;
    final keterangan = online
        ? 'Anda siap menerima pesanan.'
        : 'Anda tidak menerima pesanan baru.';
    return Tappable(
      semanticLabel: '${online ? 'Online' : 'Offline'}. $keterangan',
      toggled: online,
      color: online ? AppColors.kunyit : AppColors.plum,
      borderColor: online ? null : AppColors.plum300,
      focusColor: Colors.white,
      radius: AppRadius.card,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          spacing: 16,
          children: [
            _svg(online ? 'circle_check' : 'circle_minus', 36, fg),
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

class _NextAppointment extends StatelessWidget {
  const _NextAppointment({
    required this.time,
    required this.service,
    required this.place,
  });

  final String time;
  final String service;
  final String place;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Jadwal berikutnya',
          style: appText(16, weight: FontWeight.w600, color: AppColors.plum),
        ),
        DisplayTitle(time, size: 56),
        const SizedBox(height: 4),
        Text(service, style: appText(20, weight: FontWeight.w600)),
        Text(place, style: appText(17, color: AppColors.inkMuted)),
      ],
    ),
  );
}

/// Baris label dan nilai. Nilai turun ke baris baru bila tidak muat.
class _LedgerRow extends StatelessWidget {
  const _LedgerRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        children: [
          Text(label, style: appText(17, color: AppColors.inkMuted)),
          Text(value, style: appText(20, weight: FontWeight.w700)),
        ],
      ),
    ),
  );
}

/// Fitur yang belum ada: terlihat, berlabel jelas, dan bukan tombol.
class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.title, required this.note});
  final String title;
  final String note;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.plum50,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: appText(18, weight: FontWeight.w700)),
          Text(note, style: appText(16, color: AppColors.inkMuted)),
        ],
      ),
    ),
  );
}

/// Navigasi: bar bawah di layar sempit, rel kiri di layar lebar. Tab aktif
/// ditandai blok plum dan teks tebal.
class _Nav extends StatelessWidget {
  const _Nav({
    required this.index,
    required this.onTap,
    required this.vertical,
  });

  final int index;
  final ValueChanged<int> onTap;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    const line = BorderSide(color: AppColors.divider);
    return FocusTraversalGroup(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: vertical
              ? const Border(right: line)
              : const Border(top: line),
        ),
        child: SafeArea(
          right: !vertical,
          child: vertical
              ? SizedBox(
                  width: 128,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      spacing: 8,
                      children: [
                        for (var i = 0; i < _tabs.length; i++)
                          _item(context, i),
                      ],
                    ),
                  ),
                )
              : Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: LayoutBuilder(
                        builder: (context, box) {
                          // Label terpanjang, "Pendapatan", selebar 72 pada
                          // teks 100%. Bila tidak muat, jadi dua baris.
                          final grid =
                              MediaQuery.textScalerOf(context).scale(72) >
                              (box.maxWidth - 12) / 4;
                          if (!grid) return _row(context, 0, 4, false);
                          return Column(
                            spacing: 4,
                            children: [
                              _row(context, 0, 2, true),
                              _row(context, 2, 4, true),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, int from, int to, bool beside) => Row(
    spacing: 4,
    children: [
      for (var i = from; i < to; i++)
        Expanded(child: _item(context, i, beside: beside)),
    ],
  );

  /// [beside]: ikon di samping label, untuk susunan dua baris.
  Widget _item(BuildContext context, int i, {bool beside = false}) {
    final (label, icon) = _tabs[i];
    final active = i == index;
    final color = active ? Colors.white : AppColors.inkMuted;
    return Tappable(
      semanticLabel: label,
      selected: active,
      color: active ? AppColors.plum : AppColors.surface,
      focusColor: active ? AppColors.kunyit : AppColors.ink,
      radius: AppRadius.input,
      onTap: () => onTap(i),
      child: Container(
        constraints: BoxConstraints(minHeight: beside ? 52 : 60),
        width: double.infinity,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Flex(
            direction: beside ? Axis.horizontal : Axis.vertical,
            mainAxisSize: MainAxisSize.min,
            spacing: beside ? 8 : 4,
            children: [
              _svg(icon, 24, color),
              Text(
                label,
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(maxScaleFactor: vertical ? 1.3 : 1.5),
                style: appText(
                  13,
                  weight: active ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol di halaman konten tidak melar selebar layar desktop.
Widget _narrow(Widget child) => ConstrainedBox(
  constraints: const BoxConstraints(maxWidth: 400),
  child: child,
);

Widget _svg(String name, double size, Color color) => SvgPicture.asset(
  'assets/icons/$name.svg',
  width: size,
  height: size,
  excludeFromSemantics: true,
  colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
);
