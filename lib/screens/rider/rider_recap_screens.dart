import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/recap.dart';
import '../../models/rider_state.dart';
import '../../widgets/menu_photo.dart';
import '../../widgets/recap_item_body.dart';
import 'rider_widgets.dart';

Widget _back(BuildContext context, String title) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(Icons.arrow_back, color: riderDark)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
      ]),
    );

/// Rekap per item, per hari atau per bulan (gerobak rider).
class RiderRecapItemScreen extends StatelessWidget {
  const RiderRecapItemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RiderState.instance,
      builder: (context, _) => RiderScaffold(
        navIndex: 1,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _back(context, 'Rekap per Item'),
          RecapItemBody(
            days: riderRecap(),
            menus: riderRecapMenus,
            onOpenDay: (d) => Navigator.push(context,
                MaterialPageRoute(builder: (_) => RiderDayDetailScreen(day: d))),
          ),
        ]),
      ),
    );
  }
}

/// Detail rekap orderan satu hari: ringkasan, per item, dan daftar transaksi.
class RiderDayDetailScreen extends StatelessWidget {
  const RiderDayDetailScreen({super.key, required this.day});
  final DayRecap day;

  String _itemsText(Map<String, int> m) =>
      m.entries.map((e) => '${e.value}x ${e.key}').join(', ');

  void _txnSheet(BuildContext context, Txn t) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Transaksi ${t.time}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
                Text(t.online ? 'Antar Kuy! (online)' : 'Kasir gerobak',
                    style: const TextStyle(fontSize: 13, color: riderMuted)),
                const Divider(height: 22),
                for (final e in t.items.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      Expanded(
                          child: Text('${e.value}x ${e.key}',
                              style: const TextStyle(fontSize: 15))),
                      Text(rpf(e.value * recapPrice[e.key]!),
                          style: const TextStyle(fontSize: 15)),
                    ]),
                  ),
                const Divider(height: 22),
                Row(children: [
                  const Expanded(
                      child: Text('Total',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800))),
                  Text(rpf(t.total),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                ]),
              ]),
        ),
      ),
    );
  }

  Widget _stat(String l, String v) => Expanded(
        child: Column(children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(v,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 2),
          Text(l,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: riderMuted)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final txns = txnsOf(day);
    final today = sameDay(day.date, recapToday);
    return RiderScaffold(
      navIndex: 1,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _back(context, 'Detail Hari ${shortDate(day.date)}'),
        RiderCard(
          padding: 16,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(today ? 'Hari ini · ${longDate(day.date)}' : longDate(day.date),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Row(children: [
              _stat('Cup terjual', '${day.totalCups}'),
              _stat('Pendapatan', rpf(day.revenue)),
              _stat('Transaksi', '${txns.length}'),
            ]),
            const Divider(height: 24),
            Row(children: [
              const Expanded(
                  child: Text('QRIS', style: TextStyle(fontSize: 14))),
              Text(rpf(day.qris),
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              const Expanded(
                  child: Text('Cash', style: TextStyle(fontSize: 14))),
              Text(rpf(day.cash),
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700)),
            ]),
            if (day.totalBroken > 0) ...[
              const SizedBox(height: 4),
              Row(children: [
                const Expanded(
                    child: Text('Barang rusak',
                        style: TextStyle(fontSize: 14, color: AppColors.danger))),
                Text('${day.totalBroken} cup',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.danger)),
              ]),
            ],
          ]),
        ),
        const SizedBox(height: 16),
        const Text('Per item',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        RiderCard(
          child: Column(children: [
            for (final m in riderRecapMenus)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  MenuPhoto(m, size: 44, radius: 8),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(m, style: const TextStyle(fontSize: 14))),
                  Text('${day.cups[m] ?? 0} cup',
                      style: const TextStyle(fontSize: 14)),
                  SizedBox(
                      width: 96,
                      child: Text(rpf(day.revenueOf(m)),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700))),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        const Text('Daftar transaksi',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        for (final t in txns)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () => _txnSheet(context, t),
              child: RiderCard(
                child: Row(children: [
                  SizedBox(
                      width: 52,
                      child: Text(t.time,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w800))),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final e in t.items.entries)
                            Text(
                                '${e.value}x ${e.key} · ${rpf(recapPrice[e.key]!)}',
                                style: const TextStyle(fontSize: 13)),
                          if (t.online)
                            const Text('Antar Kuy!',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.amberDark)),
                        ]),
                  ),
                  Text(rpf(t.total),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800)),
                  const Icon(Icons.chevron_right, size: 18),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Detail satu pesanan online (Antar Kuy!) dari riwayat.
class RiderOrderDetailScreen extends StatelessWidget {
  const RiderOrderDetailScreen({super.key, required this.order});
  final OnlineOrder order;

  Widget _row(String l, String v, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 104,
              child: Text(l,
                  style: const TextStyle(fontSize: 13, color: riderMuted))),
          Expanded(
              child: Text(v,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700, color: color))),
        ]),
      );

  /// Baris item: "2X Citrus Americano" -> jumlah, nama, harga satuan, subtotal.
  Widget _itemRow(String l) {
    final m = RegExp(r'(\d+)\s*[Xx]\s*(.+)').firstMatch(l);
    final qty = m == null ? 1 : int.parse(m.group(1)!);
    final name = m == null ? l : m.group(2)!;
    var price = 0;
    for (final e in recapPrice.entries) {
      if (name.contains(e.key)) price = e.value;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        SizedBox(
            width: 34,
            child: Text('${qty}x',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w800))),
        Expanded(child: Text(name, style: const TextStyle(fontSize: 14))),
        if (price > 0)
          Text('${rpf(price)} · ${rpf(price * qty)}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = order;
    final rejected = o.status == 'ditolak';
    final lines = o.items.split(',').map((e) => e.trim()).toList();
    return RiderScaffold(
      navIndex: 1,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _back(context, 'Detail Pesanan No.${o.id}'),
        RiderCard(
          padding: 16,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(
                  child: Text('Antar Kuy!',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: rejected ? AppColors.dangerBg : AppColors.greenBg,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(rejected ? 'Ditolak' : 'Selesai',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: rejected ? AppColors.danger : AppColors.green)),
              ),
            ]),
            const Divider(height: 22),
            _row('Pemesan', o.customer),
            _row('Gerobak', '${RiderState.instance.cart} · Bang ${RiderState.instance.name}'),
            _row('Titik antar', o.point),
            _row('Alamat', o.address),
            if (rejected) _row('Alasan ditolak', o.reason, color: AppColors.danger),
          ]),
        ),
        const SizedBox(height: 14),
        const Text('Item pesanan',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        RiderCard(
          padding: 16,
          child: Column(children: [
            for (final l in lines) _itemRow(l),
            const Divider(height: 22),
            Row(children: [
              const Expanded(
                  child: Text('Total',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              Text(rpf(o.total),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
            ]),
          ]),
        ),
      ]),
    );
  }
}
