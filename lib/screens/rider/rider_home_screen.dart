import '../../widgets/live_transfers.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/rider_state.dart';
import '../../widgets/sheets.dart';
import 'damage_report_screen.dart';
import 'kasir_screen.dart';
import 'online_orders_screen.dart';
import 'rider_widgets.dart';
import 'rider_live_overview.dart';
import '../../widgets/live_location_stock.dart';
import 'stock_request_screen.dart';

/// Beranda Rider: status Aktif/Istirahat, 4 menu utama, peringatan checker, penjualan.
class RiderHomeScreen extends StatelessWidget {
  const RiderHomeScreen({super.key});

  void _open(BuildContext context, Widget page, {bool needActive = true}) {
    final s = RiderState.instance;
    if (needActive && !s.active) {
      snack(context,
          'Kamu sedang istirahat. Ketuk status di atas untuk beralih ke Aktif.');
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RiderState.instance,
      builder: (context, _) {
        final s = RiderState.instance;
        final pending = s.incoming != null && s.orders.isNotEmpty;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
          child: Column(children: [
            const RiderLiveOverview(),
            const LiveTransfers(role: 'RIDER'),
            const LiveLocationStock(role: 'RIDER'),
            GestureDetector(
              onTap: () {
                s.setActive(!s.active);
                snack(
                    context,
                    s.active
                        ? 'Status: Aktif, siap berjualan'
                        : 'Status: Istirahat');
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                    color: s.active ? riderDark : const Color(0xFF5C554A),
                    borderRadius: BorderRadius.circular(14)),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(
                        'Status berjualan : ${s.active ? 'Aktif' : 'Istirahat'}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(width: 6),
                    Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: s.active
                                ? const Color(0xFF3EDB5A)
                                : const Color(0xFFE53935))),
                  ]),
                  Text(
                      'ketuk untuk beralih ke ${s.active ? 'Istirahat' : 'Aktif'}',
                      style:
                          const TextStyle(color: Colors.white, fontSize: 12)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: _tile(
                      context,
                      Icons.shopping_cart_outlined,
                      'KASIR\nGEROBAK',
                      s.active,
                      () => _open(context, const KasirScreen()))),
              const SizedBox(width: 12),
              Expanded(
                  child: _tile(
                      context,
                      Icons.send_outlined,
                      pending
                          ? 'PESANAN ONLINE\n(Antar Kuy!) •'
                          : 'PESANAN ONLINE\n(Antar Kuy!)',
                      s.active,
                      () => _open(context, const OnlineOrdersScreen()))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: _tile(
                      context,
                      Icons.inventory_2_outlined,
                      'LAPOR BARANG\nRUSAK',
                      s.active,
                      () => _open(context, const DamageReportScreen()))),
              const SizedBox(width: 12),
              Expanded(
                  child: _tile(
                      context,
                      Icons.assignment_outlined,
                      'PERMINTAAN\nSTOK',
                      true,
                      () => _open(context, const StockRequestScreen(),
                          needActive: false),
                      highlight: !s.active)),
            ]),
            const SizedBox(height: 12),
            RiderCard(
              color: const Color(0xFFD9D1C2),
              onTap: () => showRiderNotifications(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Expanded(
                        child: Text('PERINGATAN DARI CHECKER!',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w800))),
                    Icon(Icons.info_outline,
                        size: 18, color: AppColors.coffeeDark),
                  ]),
                  const SizedBox(height: 6),
                  for (final n in s.notifications.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text('• $n', style: const TextStyle(fontSize: 12)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            RiderCard(
              child: Column(children: [
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Penjualan Hari ini :',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                      Text('${s.cupsToday}/100 Cup',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ]),
                _line('Pendapatan (QRIS)', fmt(s.qrisToday)),
                _line('Pendapatan (Cash)', fmt(s.cashToday)),
              ]),
            ),
            const SizedBox(height: 10),
            RiderCard(
              child: Column(children: [
                const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Penjualan Kemarin :',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                      Text('90/90 Cup',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ]),
                _line('Pendapatan (QRIS)', 'Rp.820.000'),
                _line('Pendapatan (Cash)', 'Rp.180.000'),
              ]),
            ),
          ]),
        );
      },
    );
  }

  Widget _line(String a, String b) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(a, style: const TextStyle(fontSize: 12)),
          Text(b, style: const TextStyle(fontSize: 12)),
        ]),
      );

  Widget _tile(BuildContext context, IconData icon, String label, bool on,
      VoidCallback onTap,
      {bool highlight = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 92,
        decoration: BoxDecoration(
            color: on ? AppColors.white : const Color(0xFFE7E1D4),
            borderRadius: BorderRadius.circular(14),
            border: highlight
                ? Border.all(color: AppColors.amber, width: 2)
                : null),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon,
              size: 30,
              color:
                  highlight ? AppColors.amber : (on ? riderDark : riderMuted)),
          const SizedBox(height: 6),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: highlight
                      ? AppColors.amber
                      : (on ? riderDark : riderMuted))),
        ]),
      ),
    );
  }
}
