import 'package:flutter/material.dart';

import '../mitra.dart';
import '../widgets.dart';

/// Isi tab Jadwal: pilih hari, lalu daftar pesanan hari itu.
class ScheduleTab extends StatefulWidget {
  const ScheduleTab({super.key});

  @override
  State<ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<ScheduleTab> {
  int _day = 0;

  static String _longName(int day) {
    final d = dayFromNow(day);
    final name = '${dayName(d)}, ${d.day} ${monthName(d)}';
    return day == 0 ? 'Hari ini, $name' : name;
  }

  @override
  Widget build(BuildContext context) {
    final orders = mitra.scheduleOn(_day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < 7; i++)
              ChoiceTile(
                label:
                    '${dayName(dayFromNow(i)).substring(0, 3)}\n'
                    '${dayFromNow(i).day}',
                semanticLabel: _longName(i),
                selected: i == _day,
                onTap: () => setState(() => _day = i),
              ),
          ],
        ),
        SectionTitle(_longName(_day)),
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
