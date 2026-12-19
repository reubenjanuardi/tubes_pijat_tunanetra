import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

/// Beranda mitra setelah login. Dari Figma "Halo, Budi" (26:2194 online,
/// 26:2247 offline) + navigasi bawah terapis.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

const _tabs = [
  ('Home', 'house'),
  ('Jadwal', 'calendar_days'),
  ('Pendapatan', 'wallet'),
  ('Profil', 'user'),
];

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  // shortcut: status online hanya di perangkat; kirim ke server saat endpoint
  // status_ketersediaan tersedia.
  bool _online = true;

  @override
  Widget build(BuildContext context) {
    final nama = session?.fullName.trim() ?? '';
    final namaDepan = nama.isEmpty ? 'Mitra' : nama.split(RegExp(r'\s+')).first;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              eyebrow: 'RUANG KERJA TERAPIS',
              title: 'Halo, $namaDepan',
              large: true,
            ),
            Expanded(
              child: switch (_tab) {
                0 => _beranda(),
                3 => _profil(),
                _ => Center(
                  child: Text(
                    '${_tabs[_tab].$1} belum tersedia.',
                    style: appText(18, color: AppColors.ink600),
                  ),
                ),
              },
            ),
            _NavBar(index: _tab, onTap: (i) => setState(() => _tab = i)),
          ],
        ),
      ),
    );
  }

  Widget _beranda() {
    // shortcut: angka & jadwal masih contoh dari Figma; ambil dari API mitra nanti.
    return SingleChildScrollView(
      padding: contentPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _OnlineToggle(
            online: _online,
            onTap: () => setState(() => _online = !_online),
          ),
          const SizedBox(height: 12),
          Text(
            _online
                ? 'Anda siap menerima pesanan.'
                : 'Anda tidak menerima pesanan baru.',
            style: appText(18, color: AppColors.ink600),
          ),
          const SizedBox(height: 12),
          const IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _Metric('Pesanan hari ini', '3')),
                SizedBox(width: 12),
                Expanded(child: _Metric('Rating', '★ 4,9')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const _WhiteCard('Saldo contoh', ['Rp240.000 • Contoh, belum final']),
          const SizedBox(height: 12),
          const _WhiteCard('Jadwal berikutnya', [
            'Refleksi • 14.00 • Rani',
            'Tebet • 60 menit',
          ]),
          const SizedBox(height: 12),
          AppButton(
            label: 'Panggil Pendamping',
            large: true,
            secondary: true,
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Fitur panggil pendamping belum tersedia.'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profil() => SingleChildScrollView(
    padding: contentPadding,
    child: Column(
      children: [
        _WhiteCard(session?.fullName ?? 'Mitra', [session?.email ?? '-']),
        const SizedBox(height: 12),
        AppButton(
          label: 'Keluar',
          large: true,
          secondary: true,
          onPressed: () {
            session = null;
            Navigator.of(context)
                .pushNamedAndRemoveUntil('/login', (_) => false);
          },
        ),
      ],
    ),
  );
}

class _OnlineToggle extends StatelessWidget {
  const _OnlineToggle({required this.online, required this.onTap});

  final bool online;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = online ? Colors.white : AppColors.ink900;
    return Semantics(
      button: true,
      toggled: online,
      label: 'Status ketersediaan',
      hint: online ? 'Ketuk untuk offline' : 'Ketuk untuk online',
      excludeSemantics: true,
      child: Material(
        color: online ? AppColors.primary600 : AppColors.background,
        shape: StadiumBorder(
          side: BorderSide(
            color: online ? AppColors.primary600 : AppColors.ink600,
            width: 2,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: SizedBox(
            height: 72,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/icons/${online ? 'circle_check' : 'circle_minus'}.svg',
                  width: 28,
                  height: 28,
                ),
                const SizedBox(width: 12),
                Text(
                  online ? 'ONLINE' : 'OFFLINE',
                  style: appText(24, weight: FontWeight.w700, color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.primary50,
      border: Border.all(color: AppColors.highContrast),
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: appText(16, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(value, style: appText(28, weight: FontWeight.w700)),
      ],
    ),
  );
}

class _WhiteCard extends StatelessWidget {
  const _WhiteCard(this.title, this.lines);
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: appText(20, weight: FontWeight.w600)),
        for (final l in lines)
          Text(l, style: appText(18, color: AppColors.ink600)),
      ],
    ),
  );
}

/// "Therapist navigation" dari Figma: 4 item, item aktif berlatar primary50.
class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
    child: Row(
      children: [
        for (var i = 0; i < _tabs.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(child: _navItem(i)),
        ],
      ],
    ),
  );

  Widget _navItem(int i) {
    final (label, icon) = _tabs[i];
    final active = i == index;
    final color = active ? AppColors.primary700 : AppColors.ink600;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: active ? AppColors.primary50 : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: InkWell(
          onTap: () => onTap(i),
          borderRadius: BorderRadius.circular(AppRadius.input),
          child: SizedBox(
            height: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  'assets/icons/$icon.svg',
                  width: 22,
                  height: 22,
                  colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: appText(
                    12,
                    weight: active ? FontWeight.w600 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
