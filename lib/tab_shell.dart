import 'package:flutter/material.dart';

import 'theme.dart';
import 'widgets.dart';

/// Kerangka beranda dengan empat tab, dipakai mitra dan pelanggan.
class TabShell extends StatelessWidget {
  const TabShell({
    super.key,
    required this.tabs,
    required this.index,
    required this.onTap,
    required this.page,
  });

  /// Nama tab dan nama ikonnya di `assets/icons/`.
  final List<(String, String)> tabs;
  final int index;
  final ValueChanged<int> onTap;

  /// Isi tab yang aktif, untuk layar lebar atau tidak.
  final TabPage Function(bool wide) page;

  @override
  Widget build(BuildContext context) {
    final wide = isTwoPane(context);
    final maxWidth = wide ? 880.0 : 560.0;
    final content = page(wide);
    final body = Expanded(
      // Key per tab: tiap tab mulai dari atas, tidak mewarisi posisi gulir.
      child: MediaQuery.removePadding(
        context: context,
        removeLeft: wide,
        child: FocusTraversalGroup(
          child: SingleChildScrollView(
            key: ValueKey(index),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PlumHeader(
                  title: content.title,
                  subtitle: content.subtitle,
                  maxWidth: maxWidth,
                  child: content.header,
                ),
                ContentColumn(
                  maxWidth: maxWidth,
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: content.body,
                ),
                if (wide)
                  SizedBox(height: MediaQuery.paddingOf(context).bottom),
              ],
            ),
          ),
        ),
      ),
    );
    final nav = _Nav(tabs: tabs, index: index, onTap: onTap, vertical: wide);
    return Scaffold(
      body: PlumStatusBar(
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [nav, body],
              )
            : Column(children: [body, nav]),
      ),
    );
  }
}

/// Isi satu tab: header plum, lalu [body].
class TabPage {
  const TabPage({
    required this.title,
    required this.body,
    this.subtitle,
    this.header,
  });

  final String title;
  final String? subtitle;

  /// Tampil di dalam header, di bawah judul.
  final Widget? header;
  final Widget body;
}

/// Navigasi: bar bawah di layar sempit, rel kiri di layar lebar. Tab aktif
/// ditandai blok plum dan teks tebal.
class _Nav extends StatelessWidget {
  const _Nav({
    required this.tabs,
    required this.index,
    required this.onTap,
    required this.vertical,
  });

  final List<(String, String)> tabs;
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
                        for (var i = 0; i < tabs.length; i++) _item(context, i),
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
    final (label, icon) = tabs[i];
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
