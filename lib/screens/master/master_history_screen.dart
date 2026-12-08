import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/master_state.dart';
import 'master_widgets.dart';

/// Riwayat Perubahan (audit trail). Tidak bisa dihapus atau diubah.
class MasterHistoryScreen extends StatefulWidget {
  const MasterHistoryScreen({super.key});

  @override
  State<MasterHistoryScreen> createState() => _MasterHistoryScreenState();
}

class _MasterHistoryScreenState extends State<MasterHistoryScreen> {
  int _tab = 2; // 0 hari ini, 1 7 hari, 2 semua

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MasterState.instance,
      builder: (context, _) {
        final all = MasterState.instance.audit;
        final list = switch (_tab) {
          0 => all.where((a) => a.date == MasterState.today).toList(),
          _ => all,
        };
        final dates = <String>[];
        for (final a in list) {
          if (!dates.contains(a.date)) dates.add(a.date);
        }
        const tabs = ['Hari ini', '7 hari', 'Semua'];
        return Column(children: [
          const MasterHeader(
              title: 'Riwayat Perubahan',
              subtitle: 'Audit trail semua edit stok akun master'),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                  color: masterCream,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(22)),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                          color: const Color(0xFFEFE6D3),
                          borderRadius: BorderRadius.circular(14)),
                      child: Row(children: [
                        for (var i = 0; i < 3; i++)
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _tab = i),
                              child: Container(
                                height: 36,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                    color: _tab == i
                                        ? AppColors.white
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(11)),
                                child: Text(tabs[i],
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: _tab == i
                                            ? FontWeight.w800
                                            : FontWeight.w500)),
                              ),
                            ),
                          ),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    if (list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 30),
                        child: Center(
                            child: Text('Belum ada perubahan.',
                                style: TextStyle(color: AppColors.textBrown))),
                      ),
                    for (final d in dates) ...[
                      Row(children: [
                        Expanded(
                            child: Text(d,
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w800))),
                        Text(
                            '${list.where((a) => a.date == d).length} perubahan',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.amberDark)),
                      ]),
                      const SizedBox(height: 8),
                      for (final a in list.where((a) => a.date == d))
                        _entry(a),
                      const SizedBox(height: 6),
                    ],
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: const Color(0xFFFFF0C9),
                          borderRadius: BorderRadius.circular(14)),
                      child: const Row(children: [
                        Icon(Icons.lock_outline,
                            size: 18, color: AppColors.amberDark),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                              'Riwayat tidak bisa dihapus atau diubah, termasuk oleh akun master.',
                              style: TextStyle(fontSize: 12, height: 1.3)),
                        ),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ]);
      },
    );
  }

  Widget _entry(AuditEntry a) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: CCard(
          padding: 14,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                    color: AppColors.yellow,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(a.cart,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text('${a.menu} · sisa fisik',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800)),
              ),
              Text(a.time,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textBrown)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Text('${a.before} cup',
                  style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textBrown,
                      decoration: TextDecoration.lineThrough)),
              const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward, size: 15)),
              Text('${a.after} cup',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 6),
            Text('"${a.note}"',
                style: const TextStyle(fontSize: 12.5, height: 1.3)),
            const Divider(height: 18, color: checkerLine),
            Row(children: [
              const Icon(Icons.edit_outlined,
                  size: 14, color: AppColors.amberDark),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                    '${a.who} · verifikasi awal oleh ${a.verifier}',
                    style: const TextStyle(
                        fontSize: 11.5, color: Color(0xFF5A4636))),
              ),
            ]),
          ]),
        ),
      );
}
