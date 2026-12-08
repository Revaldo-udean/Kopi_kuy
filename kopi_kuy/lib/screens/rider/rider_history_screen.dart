import 'package:flutter/material.dart';

import '../../models/rider_state.dart';
import 'rider_widgets.dart';

/// Riwayat penjualan harian rider.
class RiderHistoryScreen extends StatelessWidget {
  const RiderHistoryScreen({super.key});

  Widget _card(String title, int cups, int max, int qris, int cash) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: RiderCard(
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('$cups/$max Cup',
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Pendapatan (QRIS)', style: TextStyle(fontSize: 11)),
            Text(fmt(qris), style: const TextStyle(fontSize: 11)),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Pendapatan (Cash)', style: TextStyle(fontSize: 11)),
            Text(fmt(cash), style: const TextStyle(fontSize: 11)),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RiderState.instance,
      builder: (context, _) {
        final s = RiderState.instance;
        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
          children: [
            _card('Penjualan Hari ini :', s.cupsToday, 100, s.qrisToday, s.cashToday),
            for (final d in s.days)
              _card(d.label == 'Kemarin' ? 'Penjualan Kemarin :' : 'Penjualan ${d.label}:',
                  d.cups, d.max, d.qris, d.cash),
          ],
        );
      },
    );
  }
}
