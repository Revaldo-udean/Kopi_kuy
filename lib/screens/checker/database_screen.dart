import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/checker_state.dart';
import '../../models/rider_state.dart';
import 'checker_widgets.dart';

/// Dashboard Database: ringkasan penjualan, stok per gerobak, tabel data.
class DatabaseScreen extends StatefulWidget {
  const DatabaseScreen({super.key});

  @override
  State<DatabaseScreen> createState() => _DatabaseScreenState();
}

class _DatabaseScreenState extends State<DatabaseScreen> {
  int _range = 0; // 0 hari ini, 1 7 hari, 2 30 hari
  static const _mult = [1.0, 6.4, 27.0];
  static const _names = ['Hari ini', '7 hari', '30 hari'];

  void _table(String title, List<String> rows) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style:
                      const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Flexible(
                child: ListView(shrinkWrap: true, children: [
                  if (rows.isEmpty) const Text('Belum ada data.'),
                  for (final r in rows)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: checkerLine))),
                      child: Text(r, style: const TextStyle(fontSize: 12)),
                    ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([CheckerState.instance, RiderState.instance]),
      builder: (context, _) {
        final c = CheckerState.instance;
        final r = RiderState.instance;
        final m = _mult[_range];
        final riderDelta = (r.qrisToday + r.cashToday) - 780000;
        final sales = (c.baseSales + riderDelta) * m;
        final orders = ((86 + (r.cupsToday - 78)) * m).round();
        final riderStock = r.stock.values.fold(0, (a, b) => a + b);
        final stok503 = 41 + (riderStock - 16);
        final diff = c.attendance.length; // jumlah rider
        final stockRows = [
          for (final o in c.stockOrders)
            'Stok ${o.cart} ${o.rider} · ${o.cups} cup · ${o.status}',
        ];
        final orderRows = [
          for (final o in r.orders)
            'Pesanan ${o.id} · ${o.customer} · ${o.items} · ${rp(o.total)} · ${o.status}',
          for (final o in r.doneOrders)
            'Pesanan ${o.id} · ${o.customer} · ${o.items} · ${rp(o.total)} · ${o.status}',
        ];
        return Column(children: [
          const CheckerHeader(
              title: 'Dashboard Database', subtitle: 'Data langsung, diperbarui 12.15'),
          CheckerPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                    color: const Color(0xFFF1E9D8),
                    borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  for (var i = 0; i < 3; i++)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _range = i),
                        child: Container(
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: _range == i
                                  ? AppColors.white
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8)),
                          child: Text(_names[i],
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: _range == i
                                      ? FontWeight.w800
                                      : FontWeight.w500)),
                        ),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: _stat('Penjualan',
                        'Rp${(sales / 1000000).toStringAsFixed(2).replaceAll('.', ',')} jt',
                        '+12% dari kemarin', checkerGreen)),
                const SizedBox(width: 10),
                Expanded(
                    child: _stat('Pesanan', '$orders',
                        '${(orders * 0.7).round()} online · ${orders - (orders * 0.7).round()} gerobak',
                        AppColors.textBrown)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: _stat('Sisa stok', '${(riderStock + 37)} cup',
                        'dari 150 cup', AppColors.textBrown)),
                const SizedBox(width: 10),
                Expanded(
                    child: _stat('Selisih', 'Rp10.000', '1 rider · Aren Latte',
                        checkerRed,
                        valueColor: checkerRed)),
              ]),
              const SizedBox(height: 16),
              const Text('Stok per gerobak',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              CCard(
                padding: 12,
                child: Column(children: [
                  _bar('503', 'Gerobak 503 · ${r.name}', stok503, 60, 'Aktif',
                      checkerGreen),
                  _bar('504', 'Gerobak 504 · Udin', 12, 50, 'Hampir habis',
                      AppColors.amber),
                  _bar('507', 'Gerobak 507 · Rian', 0, 40, 'Habis', checkerRed,
                      grey: true),
                  if (diff < 0) const SizedBox.shrink(),
                ]),
              ),
              const SizedBox(height: 16),
              Row(children: [
                const Expanded(
                    child: Text('Tabel data',
                        style:
                            TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
                GestureDetector(
                  onTap: () => _table('10 tabel database', const [
                    'orders', 'payments_qris', 'daily_stocks', 'stock_requests',
                    'refills', 'damage_reports', 'attendance', 'cash_deposits',
                    'riders', 'menu_items'
                  ]),
                  child: const Text('Lihat 10 tabel',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amberDark)),
                ),
              ]),
              const SizedBox(height: 8),
              CCard(
                padding: 0,
                child: Column(children: [
                  _tbl('Pesanan', 'orders', '${r.orders.length + r.doneOrders.length + 84} baris',
                      () => _table('Pesanan (orders)', orderRows)),
                  _tbl('Pembayaran QRIS', 'payments_qris', '51 baris',
                      () => _table('Pembayaran QRIS', [
                            'QRIS hari ini · ${rp(r.qrisToday)}',
                            'Tervalidasi otomatis oleh sistem pembayaran'
                          ])),
                  _tbl('Stok harian & setoran', 'daily_stocks', '6 baris',
                      () => _table('Stok harian & setoran', stockRows),
                      last: true),
                ]),
              ),
            ]),
          ),
        ]);
      },
    );
  }

  Widget _stat(String t, String v, String sub, Color subColor,
      {Color valueColor = AppColors.coffeeDark}) {
    return CCard(
      padding: 12,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t, style: const TextStyle(fontSize: 11)),
        const SizedBox(height: 2),
        Text(v,
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.w800, color: valueColor)),
        Text(sub, style: TextStyle(fontSize: 10, color: subColor)),
      ]),
    );
  }

  Widget _bar(String no, String name, int v, int max, String st, Color c,
      {bool grey = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        CartBadge(no, grey: grey),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(name,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700))),
              Text('$v/$max',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 4),
            ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                    value: (v / max).clamp(0, 1),
                    minHeight: 5,
                    color: c,
                    backgroundColor: const Color(0xFFEFE8D8))),
            Align(
                alignment: Alignment.centerRight,
                child: Text(st,
                    style: TextStyle(
                        fontSize: 9, fontWeight: FontWeight.w700, color: c))),
          ]),
        ),
      ]),
    );
  }

  Widget _tbl(String t, String en, String rows, VoidCallback onTap,
      {bool last = false}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            border: last
                ? null
                : const Border(bottom: BorderSide(color: checkerLine))),
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
                color: const Color(0xFFFBEBD0),
                borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.storage_outlined,
                size: 15, color: AppColors.amberDark),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700)),
              Text(en, style: const TextStyle(fontSize: 10)),
            ]),
          ),
          Text(rows, style: const TextStyle(fontSize: 11)),
          const Icon(Icons.chevron_right, size: 18),
        ]),
      ),
    );
  }
}
