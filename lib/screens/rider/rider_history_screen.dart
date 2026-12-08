import 'package:flutter/material.dart';

import '../../models/recap.dart';
import '../../widgets/menu_photo.dart';
import '../../models/rider_state.dart';
import 'rider_recap_screens.dart';
import 'rider_widgets.dart';

/// Riwayat penjualan harian rider.
class RiderHistoryScreen extends StatelessWidget {
  const RiderHistoryScreen({super.key});

  Widget _card(BuildContext context, DayRecap? day, String title, int cups, int max, int qris, int cash) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: day == null
            ? null
            : () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => RiderDayDetailScreen(day: day))),
        child: RiderCard(
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            Row(children: [
              Text('$cups/$max Cup',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const Icon(Icons.chevron_right, size: 18),
            ]),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Pendapatan (QRIS)', style: TextStyle(fontSize: 12)),
            Text(fmt(qris), style: const TextStyle(fontSize: 12)),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Pendapatan (Cash)', style: TextStyle(fontSize: 12)),
            Text(fmt(cash), style: const TextStyle(fontSize: 12)),
          ]),
          if (day != null) ...[
            const Divider(height: 18),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Menu terjual',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: riderMuted)),
            ),
            const SizedBox(height: 4),
            for (final m in riderRecapMenus)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 1),
                child: Row(children: [
                  MenuPhoto(m, size: 34, radius: 6),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(m, style: const TextStyle(fontSize: 13))),
                  Text('${day.cups[m] ?? 0} cup',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700)),
                ]),
              ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Ketuk untuk lihat detail',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: riderMuted)),
          ),
        ]),
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RiderState.instance,
      builder: (context, _) {
        final s = RiderState.instance;
        final recap = riderRecap();
        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
          children: [
            RiderButton('Rekap per item (hari / bulan)',
                icon: Icons.bar_chart,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RiderRecapItemScreen()))),
            const SizedBox(height: 12),
            _card(context, recap[0], 'Penjualan Hari ini :', s.cupsToday, 100,
                s.qrisToday, s.cashToday),
            for (var i = 0; i < s.days.length; i++)
              _card(
                  context,
                  i + 1 < recap.length ? recap[i + 1] : null,
                  s.days[i].label == 'Kemarin'
                      ? 'Penjualan Kemarin :'
                      : 'Penjualan ${s.days[i].label}:',
                  s.days[i].cups,
                  s.days[i].max,
                  s.days[i].qris,
                  s.days[i].cash),
          ],
        );
      },
    );
  }
}
