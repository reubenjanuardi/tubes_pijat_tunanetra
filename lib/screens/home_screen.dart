import 'package:flutter/material.dart';

import '../api.dart';
import '../mitra.dart';
import '../theme.dart';
import '../widgets.dart';
import 'income_tab.dart';
import 'schedule_tab.dart';

/// Ruang kerja mitra setelah login: Beranda, Jadwal, Pendapatan dan Profil.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialTab = 0});

  final int initialTab;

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
  late int _tab = widget.initialTab;
  String? _onlineError;

  @override
  void initState() {
    super.initState();
    // Setelah frame pertama: refresh memberi tahu widget lain.
    WidgetsBinding.instance.addPostFrameCallback((_) => mitra.refresh());
  }

  void _goTo(int i) => setState(() => _tab = i);

  Future<void> _toggleOnline() async {
    setState(() => _onlineError = null);
    try {
      await mitra.toggleOnline();
    } on ApiException catch (e) {
      if (mounted) setState(() => _onlineError = e.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: PlumStatusBar(
      child: ListenableBuilder(
        listenable: mitra,
        builder: (context, _) {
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
            child: _OnlineToggle(online: mitra.online, onTap: _toggleOnline),
          ),
          content(_data((_) => _beranda(wide))),
        ];
      case 1:
        return [
          PlumHeader(title: 'Jadwal', maxWidth: maxWidth),
          content(_data((_) => const ScheduleTab())),
        ];
      case 2:
        return [
          PlumHeader(
            title: 'Pendapatan',
            subtitle: 'Total ${monthName(DateTime.now())}',
            maxWidth: maxWidth,
            child: mitra.loaded
                ? DisplayTitle(
                    rupiah(totalIncome(mitra.doneSince(startOfMonth()))),
                    size: 44,
                    color: AppColors.kunyit,
                  )
                : null,
          ),
          content(_data((_) => IncomeTab(wide: wide))),
        ];
      default:
        return [
          PlumHeader(title: 'Profil', maxWidth: maxWidth),
          content(_profil()),
        ];
    }
  }

  Widget _data(WidgetBuilder child) => DataView(
    loaded: mitra.loaded,
    error: mitra.error,
    onRetry: mitra.refresh,
    child: child,
  );

  Widget _beranda(bool wide) {
    final waiting = mitra.withStatus(OrderStatus.menunggu).length;
    final accepted = mitra.withStatus(OrderStatus.diterima);
    final next = accepted.firstOrNull;
    final jadwal = next == null
        ? const SoftPanel(
            title: 'Belum ada jadwal',
            note: 'Pesanan yang Anda terima akan muncul di sini.',
          )
        : BigFact(
            label: 'Jadwal berikutnya',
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
            const HelpButton(),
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
    final line = BorderSide(color: AppColors.divider);
    return FocusTraversalGroup(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: vertical ? Border(right: line) : Border(top: line),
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
    final color = active ? AppColors.onPlum : AppColors.inkMuted;
    return Tappable(
      semanticLabel: label,
      selected: active,
      color: active ? AppColors.plum : AppColors.surface,
      focusColor: active ? AppColors.focusOnPlum : AppColors.ink,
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
              AppIcon(icon, 24, color),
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
