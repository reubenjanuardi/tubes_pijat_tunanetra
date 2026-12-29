import 'package:flutter/material.dart';

import '../customer.dart';
import '../mitra.dart';
import '../widgets.dart';

/// Jam kunjungan yang bisa dipilih.
const _hours = [9, 11, 13, 15, 17];

/// Pilih hari dan jam kunjungan, lalu lanjut ke konfirmasi.
class BookingScheduleScreen extends StatefulWidget {
  const BookingScheduleScreen({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<BookingScheduleScreen> createState() => _BookingScheduleScreenState();
}

class _BookingScheduleScreenState extends State<BookingScheduleScreen> {
  // Setelah jam terakhir, hari ini sudah tidak bisa dipilih.
  // Disimpan sebagai tanggal, supaya tidak bergeser saat lewat tengah malam.
  late DateTime _date = dayFromNow(_timesOn(dayFromNow(0)).isEmpty ? 1 : 0);
  int? _hour;

  /// Jam yang belum lewat pada hari itu.
  static List<DateTime> _timesOn(DateTime date) => [
    for (final hour in _hours) DateTime(date.year, date.month, date.day, hour),
  ].where((time) => time.isAfter(DateTime.now())).toList();

  @override
  Widget build(BuildContext context) {
    final day = daysFromToday(_date);
    final times = _timesOn(_date);
    // Pindah hari mempertahankan jam yang dipilih, selama masih tersedia.
    final time =
        times.where((t) => t.hour == _hour).firstOrNull ?? times.firstOrNull;
    return AppScreen(
      title: 'Pilih jadwal',
      subtitle: widget.draft.title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 24,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              const SectionTitle('Tanggal'),
              DayPicker(
                days: 7,
                selected: day,
                onSelected: (day) => setState(() => _date = dayFromNow(day)),
              ),
            ],
          ),
          if (time == null)
            const SoftPanel(
              title: 'Jam kunjungan di tanggal itu sudah lewat',
              note: 'Pilih tanggal lain.',
            )
          else ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                const SectionTitle('Jam kunjungan'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in times)
                      ChoiceTile(
                        label: clock(t),
                        semanticLabel: 'Jam ${clock(t)}',
                        selected: t == time,
                        onTap: () => setState(() => _hour = t.hour),
                      ),
                  ],
                ),
              ],
            ),
            BigFact(
              label: 'Jadwal pilihan Anda',
              value: clock(time),
              note: DayPicker.longName(day),
            ),
          ],
        ],
      ),
      actions: [
        if (time != null)
          AppButton(
            label: 'Lanjut',
            onPressed: () => Navigator.of(context).pushNamed(
              '/pelanggan/konfirmasi',
              arguments: widget.draft.at(time),
            ),
          ),
      ],
    );
  }
}
