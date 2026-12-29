import 'package:flutter/material.dart';

import '../../core/services/api_client.dart';
import '../../core/services/session_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../models/checker_state.dart';
import '../../models/rider_state.dart';
import '../../widgets/menu_photo.dart';
import 'checker_widgets.dart';
import 'recap_screen.dart';
import 'stock_input_screen.dart';
import 'verifikasi_screens.dart';

/// Beranda Checker: tugas hari ini, 4 menu, perlu perhatian, stok gudang.
class CheckerHomeScreen extends StatefulWidget {
  const CheckerHomeScreen({super.key});

  @override
  State<CheckerHomeScreen> createState() => _CheckerHomeScreenState();
}

class _CheckerHomeScreenState extends State<CheckerHomeScreen> {
  @override
  void initState() {
    super.initState();
    _syncWarehouse();
  }

  Future<void> _syncWarehouse() async {
    try {
      final token = await SessionStorage().readValidToken();
      if (token == null) return;
      final api = ApiClient();
      final whRes = await api.get('/inventory/warehouses', token: token);
      final whList = whRes['data'];
      if (whList is! List || whList.isEmpty) return;
      final whId = whList.first['id'].toString();
      final balRes = await api.get(
        '/inventory/balances?warehouseId=$whId&limit=100',
        token: token,
      );
      final rows = balRes['data'];
      if (rows is! List) return;
      final totals = <String, int>{};
      for (final row in rows) {
        if (row is! Map || row['bucket'] != 'AVAILABLE') continue;
        final batch = row['batch'];
        final product = batch is Map ? batch['product'] : null;
        final name = product is Map ? product['name']?.toString() : null;
        if (name == null || name.isEmpty) continue;
        final oh = int.tryParse((row['quantityOnHand'] ?? '0').toString()) ?? 0;
        final h = int.tryParse((row['quantityHeld'] ?? '0').toString()) ?? 0;
        totals[name] = (totals[name] ?? 0) + (oh > h ? oh - h : 0);
      }
      if (totals.isEmpty || !mounted) return;
      CheckerState.instance.update(() {
        totals.forEach((k, v) => CheckerState.instance.warehouse[k] = v);
      });
    } catch (_) {}
  }

  void _go(int section) {
    verifSection.value = section;
    checkerTab.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable:
          Listenable.merge([CheckerState.instance, RiderState.instance]),
      builder: (context, _) {
        final s = CheckerState.instance;
        final first =
            s.reports.where((r) => r.status == 'menunggu').firstOrNull;
        return Column(children: [
          const CheckerHeader(home: true),
          CheckerPanel(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: AppColors.coffeeDark,
                    borderRadius: BorderRadius.circular(16)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Expanded(
                            child: Text('Tugas hari ini',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 11))),
                        const Text('Senin 02 Oktober 2026',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 10)),
                      ]),
                      const SizedBox(height: 4),
                      Text(
                          s.totalPending == 0
                              ? 'Semua sudah diverifikasi'
                              : '${s.totalPending} menunggu verifikasi',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800)),
                    ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: _tile(Icons.event_note_outlined, 'Stok besok',
                        '${s.pendingStock} pengajuan', () => _go(0))),
                const SizedBox(width: 10),
                Expanded(
                    child: _tile(Icons.local_shipping_outlined, 'Refill',
                        '${s.pendingRefill} menunggu', () => _go(1))),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: _tile(Icons.warning_amber_rounded, 'Lapor kerusakan',
                        '${s.pendingReports} laporan', () => _go(2))),
                const SizedBox(width: 10),
                Expanded(
                    child: _tile(Icons.grid_view_rounded, 'Absen & setoran',
                        '${s.pendingAbsen} rider', () => _go(3))),
              ]),
              const SizedBox(height: 16),
              const Text('Perlu perhatian',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              CCard(
                padding: 0,
                child: Column(children: [
                  _alert('Gerobak 503 minta refill Kopi Susu',
                      'Sisa 2 cup · 2 menit lalu', checkerRed, () => _go(1)),
                  _alert(
                      'Stok Matcha Latte di gudang tinggal ${s.warehouse['Matcha Latte']}',
                      'Kurang 6 untuk pesanan besok',
                      AppColors.amberDark,
                      () => _go(0)),
                  _alert(
                      first == null
                          ? 'Tidak ada laporan baru'
                          : 'Laporan rusak ${first.menu} dari ${first.cart}',
                      first == null
                          ? 'Semua laporan sudah dicek'
                          : 'Belum dicek sejak ${first.time}',
                      AppColors.amberDark,
                      () => _go(2),
                      last: true),
                ]),
              ),
              const SizedBox(height: 16),
              Row(children: [
                const Expanded(
                    child: Text('Stok gudang',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800))),
                GestureDetector(
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const StockInputScreen()))
                      .then((_) => _syncWarehouse()),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                        color: AppColors.coffeeDark,
                        borderRadius: BorderRadius.circular(10)),
                    child: const Row(children: [
                      Icon(Icons.add, size: 14, color: Colors.white),
                      SizedBox(width: 4),
                      Text('Input stok',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              CCard(
                padding: 14,
                child: Column(children: [
                  Row(children: [
                    for (final m in checkerMenu)
                      Expanded(
                        child: Column(children: [
                          MenuPhoto(m.name, size: 46, radius: 8),
                          const SizedBox(height: 4),
                          Text('${s.warehouse[m.name]}',
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: (s.warehouse[m.name] ?? 0) < 20
                                      ? checkerRed
                                      : AppColors.coffeeDark)),
                          Text(m.name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 9)),
                          const SizedBox(height: 4),
                          Container(
                              width: 34,
                              height: 3,
                              color: (s.warehouse[m.name] ?? 0) < 20
                                  ? checkerRed
                                  : AppColors.amber),
                        ]),
                      ),
                  ]),
                  const SizedBox(height: 8),
                  const Text('cup tersedia',
                      style:
                          TextStyle(fontSize: 10, color: AppColors.textBrown)),
                ]),
              ),
              const SizedBox(height: 16),
              Row(children: [
                const Expanded(
                  child: Text('Stok harian',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                ),
                GestureDetector(
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const CheckerRecapScreen())),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                        color: AppColors.coffeeDark,
                        borderRadius: BorderRadius.circular(10)),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.bar_chart, size: 15, color: Colors.white),
                      SizedBox(width: 5),
                      Text('Rekap per item',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ]),
              const Text('Semua gerobak · Senin 02 Oktober 2026',
                  style: TextStyle(fontSize: 10, color: AppColors.textBrown)),
              const SizedBox(height: 8),
              _dailyTable(),
            ]),
          ),
        ]);
      },
    );
  }

  /// Tabel stok harian per menu: keluar ke gerobak, terjual, rusak, sisa.
  Widget _dailyTable() {
    final r = RiderState.instance;
    // Gerobak lain (504, 506, 507) memakai angka contoh; gerobak 503 mengikuti aplikasi Rider.
    const keluar = {
      'Kopi Susu': 60,
      'Americano': 60,
      'Aren Latte': 60,
      'Matcha Latte': 60,
      'Ice Chocolate': 45
    };
    const soldOther = {
      'Kopi Susu': 33,
      'Americano': 30,
      'Aren Latte': 31,
      'Matcha Latte': 29,
      'Ice Chocolate': 30
    };
    Widget cell(String t, {bool head = false, Color? c, int flex = 1}) =>
        Expanded(
            flex: flex,
            child: Text(t,
                textAlign: flex == 2 ? TextAlign.left : TextAlign.center,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: head ? FontWeight.w700 : FontWeight.w500,
                    color: c)));
    var totKeluar = 0, totJual = 0, totRusak = 0, totSisa = 0;
    final rows = <Widget>[];
    for (final m in checkerMenu) {
      final k = keluar[m.name]!;
      final isRider = r.stock.containsKey(m.name);
      final jual = soldOther[m.name]! + (isRider ? r.sold(m.name) : 0);
      final rusak = isRider ? (r.broken[m.name] ?? 0) : 0;
      final sisa = (k - jual - rusak).clamp(0, 9999);
      totKeluar += k;
      totJual += jual;
      totRusak += rusak;
      totSisa += sisa;
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          cell(m.name, flex: 2, head: true),
          cell('$k'),
          cell('$jual'),
          cell('$rusak', c: rusak > 0 ? checkerRed : null),
          cell('$sisa', c: sisa < 10 ? checkerRed : null),
        ]),
      ));
    }
    return CCard(
      padding: 12,
      child: Column(children: [
        Row(children: [
          cell('Menu', flex: 2, head: true),
          cell('Keluar', head: true),
          cell('Jual', head: true),
          cell('Rusak', head: true),
          cell('Sisa', head: true),
        ]),
        const Divider(height: 10, color: checkerLine),
        ...rows,
        const Divider(height: 10, color: checkerLine),
        Row(children: [
          cell('Total', flex: 2, head: true),
          cell('$totKeluar', head: true),
          cell('$totJual', head: true),
          cell('$totRusak', head: true),
          cell('$totSisa', head: true),
        ]),
      ]),
    );
  }

  Widget _tile(IconData icon, String title, String badge, VoidCallback onTap) {
    return CCard(
      onTap: onTap,
      padding: 14,
      child: SizedBox(
        height: 70,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: const Color(0xFFFBEBD0),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: AppColors.amberDark),
            ),
            const Spacer(),
            Text(badge,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.amberDark)),
          ]),
          const Spacer(),
          Text(title,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }

  Widget _alert(String t, String sub, Color dot, VoidCallback onTap,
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
          Icon(Icons.circle, size: 7, color: dot),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
              Text(sub,
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.textBrown)),
            ]),
          ),
        ]),
      ),
    );
  }
}
