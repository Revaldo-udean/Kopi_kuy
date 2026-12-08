import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/checker_state.dart';
import 'checker_widgets.dart';
import 'verifikasi_screens.dart';

/// Beranda Checker: tugas hari ini, 4 menu, perlu perhatian, stok gudang.
class CheckerHomeScreen extends StatelessWidget {
  const CheckerHomeScreen({super.key});

  void _go(int section) {
    verifSection.value = section;
    checkerTab.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CheckerState.instance,
      builder: (context, _) {
        final s = CheckerState.instance;
        final first = s.reports.where((r) => r.status == 'menunggu').firstOrNull;
        return Column(children: [
          const CheckerHeader(home: true),
          CheckerPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: AppColors.coffeeDark,
                    borderRadius: BorderRadius.circular(16)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Expanded(
                        child: Text('Tugas hari ini',
                            style: TextStyle(color: Colors.white70, fontSize: 11))),
                    const Text('Senin 02 Oktober 2026',
                        style: TextStyle(color: Colors.white70, fontSize: 10)),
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
                  _alert(
                      'Gerobak 503 minta refill Kopi Susu',
                      'Sisa 2 cup · 2 menit lalu',
                      checkerRed,
                      () => _go(1)),
                  _alert(
                      'Stok Matcha di gudang tinggal ${s.warehouse['Matcha']}',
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
              const Text('Stok gudang',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              CCard(
                padding: 14,
                child: Column(children: [
                  Row(children: [
                    for (final m in checkerMenu)
                      Expanded(
                        child: Column(children: [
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
                      style: TextStyle(fontSize: 10, color: AppColors.textBrown)),
                ]),
              ),
            ]),
          ),
        ]);
      },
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
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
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
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
