import 'package:flutter/material.dart';

import '../api.dart';
import '../customer.dart';
import '../mitra.dart';
import '../theme.dart';
import '../widgets.dart';

/// Isi tab Beranda pelanggan: pilih layanan, durasi dan terapis.
class BookingFormTab extends StatelessWidget {
  const BookingFormTab({
    super.key,
    required this.wide,
    required this.draft,
    required this.onChanged,
    required this.onBookNow,
    required this.onSchedule,
  });

  final bool wide;
  final BookingDraft draft;
  final ValueChanged<BookingDraft> onChanged;
  final VoidCallback onBookNow;
  final VoidCallback onSchedule;

  /// [gender] dibungkus fungsi karena null adalah pilihan yang sah: bebas.
  void _change({
    MassageService? service,
    int? minutes,
    Gender? Function()? gender,
  }) => onChanged(
    BookingDraft(
      service: service ?? draft.service,
      minutes: minutes ?? draft.minutes,
      gender: gender == null ? draft.gender : gender(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final catalog = customer.catalog!;
    final services = _Group(
      title: 'Pilih layanan',
      child: _ServiceGrid(
        children: [
          for (final service in catalog.prices.keys)
            _ServiceCard(
              service: service,
              price: catalog.prices[service]![draft.minutes]!,
              selected: service == draft.service,
              onTap: () => _change(service: service),
            ),
        ],
      ),
    );
    final options = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        _Group(
          title: 'Durasi',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final minutes in catalog.durations)
                ChoiceTile(
                  label: '$minutes menit',
                  selected: minutes == draft.minutes,
                  onTap: () => _change(minutes: minutes),
                ),
            ],
          ),
        ),
        _Group(
          title: 'Terapis',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final gender in [null, ...Gender.values])
                ChoiceTile(
                  label: gender?.label ?? 'Bebas',
                  selected: gender == draft.gender,
                  onTap: () => _change(gender: () => gender),
                ),
            ],
          ),
        ),
        NarrowBox(
          child: Column(
            spacing: 12,
            children: [
              AppButton(label: 'Pesan sekarang', onPressed: onBookNow),
              AppButton(
                label: 'Pilih jadwal',
                style: AppButtonStyle.secondary,
                onPressed: onSchedule,
              ),
            ],
          ),
        ),
      ],
    );
    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 40,
            children: [
              Expanded(child: services),
              Expanded(child: options),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 24,
            children: [services, options],
          );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [SectionTitle(title), child],
  );
}

/// Dua kolom sama tinggi. Satu kolom bila layarnya sempit atau teksnya besar.
class _ServiceGrid extends StatelessWidget {
  const _ServiceGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final needed = MediaQuery.textScalerOf(context).scale(150) * 2;
      if (box.maxWidth < needed) {
        return Column(spacing: 12, children: children);
      }
      return Column(
        spacing: 12,
        children: [
          for (var i = 0; i < children.length; i += 2)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Expanded(child: children[i]),
                  Expanded(
                    child: i + 1 < children.length
                        ? children[i + 1]
                        : const SizedBox(),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.price,
    required this.selected,
    required this.onTap,
  });

  final MassageService service;
  final int price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onPlum : AppColors.ink;
    return Tappable(
      semanticLabel:
          '${service.label}. ${service.description} ${rupiah(price)}',
      selected: selected,
      color: selected ? AppColors.plum : AppColors.surface,
      borderColor: selected ? null : AppColors.line,
      focusColor: selected ? AppColors.focusOnPlum : AppColors.ink,
      radius: AppRadius.card,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 8,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.label,
                  style: appText(
                    18,
                    weight: FontWeight.w700,
                    color: fg,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  service.description,
                  style: appText(
                    16,
                    color: selected ? AppColors.onPlum : AppColors.inkMuted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    rupiah(price),
                    style: appText(17, weight: FontWeight.w700, color: fg),
                  ),
                ),
                // Pilihan juga ditandai bentuk, tidak hanya warna.
                if (selected) Icon(Icons.check_circle, color: fg),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
