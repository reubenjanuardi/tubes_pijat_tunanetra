import 'package:flutter/material.dart';

import '../mitra.dart';
import '../widgets.dart';

/// Isi tab Jadwal: pilih hari, lalu daftar pesanan hari itu.
class ScheduleTab extends StatefulWidget {
  const ScheduleTab({super.key, this.initialDay = 0});

  /// Dihitung dari hari ini.
  final int initialDay;

  @override
  State<ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<ScheduleTab> {
  late int _day = widget.initialDay;

  @override
  Widget build(BuildContext context) {
    final orders = mitra.scheduleOn(_day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        DayPicker(
          days: scheduleDays,
          selected: _day,
          onSelected: (day) => setState(() => _day = day),
        ),
        SectionTitle(DayPicker.longName(_day)),
        if (orders.isEmpty)
          const SoftPanel(
            title: 'Belum ada jadwal',
            note: 'Pesanan yang Anda terima untuk tanggal ini akan muncul di sini.',
          )
        else
          Column(spacing: 12, children: [for (final o in orders) OrderTile(o)]),
        const NarrowBox(child: HelpButton()),
      ],
    );
  }
}
