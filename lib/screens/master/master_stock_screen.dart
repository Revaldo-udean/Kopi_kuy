import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/master_state.dart';
import 'master_stock_detail_screen.dart';
import 'master_widgets.dart';

/// Pengelolaan Stok: daftar gerobak setelah verifikasi sore.
class MasterStockScreen extends StatefulWidget {
  const MasterStockScreen({super.key});

  @override
  State<MasterStockScreen> createState() => _MasterStockScreenState();
}

class _MasterStockScreenState extends State<MasterStockScreen> {
  int _tab = 0; // 0 semua, 1 bisa diedit, 2 belum

  void _open(MasterCart c) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => MasterStockDetailScreen(no: c.no)));
  }

  Widget _row(MasterCart c) {
    final locked = c.status == 'pending';
    final Widget tag = switch (c.status) {
      'verified' => const Tag('Bisa diedit',
          color: checkerGreen, bg: AppColors.greenBg),
      'edited' => const Tag('Diedit'),
      _ => const Tag('Belum diverifikasi',
          color: AppColors.textBrown, bg: Color(0xFFE7E1D4)),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => _open(c),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: locked ? const Color(0xFFF1EBDD) : AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: checkerLine)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CartBadge(c.no, grey: locked),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(c.rider,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: locked ? AppColors.textBrown : null)),
                  ),
                  tag,
                ]),
                const SizedBox(height: 3),
                Text(masterCartSub(c),
                    style: const TextStyle(fontSize: 12, color: Color(0xFF5A4636))),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Icon(locked ? Icons.lock_outline : Icons.chevron_right,
                      size: 18, color: AppColors.textBrown),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MasterState.instance,
      builder: (context, _) {
        final s = MasterState.instance;
        final all = s.carts;
        final done = all.where((c) => c.unlocked).toList();
        final wait = all.where((c) => !c.unlocked).toList();
        final labels = [
          'Semua (${all.length})',
          'Bisa diedit (${done.length})',
          'Belum (${wait.length})'
        ];
        return Column(children: [
          const MasterHeader(
              title: 'Pengelolaan Stok',
              subtitle: 'Sisa barang setelah absen sore'),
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
                                child: FittedBox(
                                  child: Text(labels[i],
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: _tab == i
                                              ? FontWeight.w800
                                              : FontWeight.w500)),
                                ),
                              ),
                            ),
                          ),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    if (_tab != 2) ...[
                      Row(children: [
                        const Expanded(
                          child: Text('Verifikasi sore selesai',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700)),
                        ),
                        const Text('Edit aktif',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.amberDark)),
                      ]),
                      const SizedBox(height: 8),
                      for (final c in done) _row(c),
                    ],
                    if (_tab != 1) ...[
                      const SizedBox(height: 6),
                      Row(children: [
                        const Expanded(
                          child: Text('Belum diverifikasi checker',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700)),
                        ),
                        const Text('Edit nonaktif',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.amberDark)),
                      ]),
                      const SizedBox(height: 8),
                      for (final c in wait) _row(c),
                    ],
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: const Color(0xFFFFF0C9),
                          borderRadius: BorderRadius.circular(14)),
                      child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(Icons.info_outline,
                            size: 18, color: AppColors.amberDark),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                              'Edit stok hanya aktif setelah checker menyelesaikan verifikasi absen sore gerobak tersebut.',
                              style: TextStyle(fontSize: 12, height: 1.35)),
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
}
