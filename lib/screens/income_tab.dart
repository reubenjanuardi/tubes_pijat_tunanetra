import 'package:flutter/material.dart';

import '../mitra.dart';
import '../widgets.dart';

/// Isi tab Pendapatan: total per periode, transaksinya, dan pembagian bulan ini.
class IncomeTab extends StatefulWidget {
  const IncomeTab({super.key, required this.wide});
  final bool wide;

  @override
  State<IncomeTab> createState() => _IncomeTabState();
}

class _IncomeTabState extends State<IncomeTab> {
  bool _weekly = false;

  @override
  Widget build(BuildContext context) {
    // Mingguan: 7 hari terakhir termasuk hari ini.
    final items = mitra.doneSince(dayFromNow(_weekly ? -6 : 0));
    final month = mitra.doneSince(startOfMonth());
    final own = totalIncome(month);
    final paid = month.fold(0, (sum, o) => sum + o.total);

    final period = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 20,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: ChoiceTile(
                label: 'Harian',
                selected: !_weekly,
                onTap: () => setState(() => _weekly = false),
              ),
            ),
            Expanded(
              child: ChoiceTile(
                label: 'Mingguan',
                selected: _weekly,
                onTap: () => setState(() => _weekly = true),
              ),
            ),
          ],
        ),
        BigFact(
          label: _weekly ? '7 hari terakhir' : 'Hari ini',
          value: rupiah(totalIncome(items)),
          size: 44,
          note: '${items.length} pesanan selesai',
        ),
        Column(
          children: [
            for (final o in items)
              LedgerRow(dayAndClock(o.completedAt!), rupiah(o.income)),
          ],
        ),
      ],
    );
    final share = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Pembagian bulan ini'),
        const SizedBox(height: 12),
        LedgerRow('Bagian Anda', rupiah(own)),
        LedgerRow('Bagian organisasi', rupiah(paid - own)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        if (widget.wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 40,
            children: [
              Expanded(child: period),
              Expanded(child: share),
            ],
          )
        else ...[
          period,
          share,
        ],
        const NarrowBox(child: HelpButton()),
      ],
    );
  }
}
