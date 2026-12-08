import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/master_state.dart';
import 'master_widgets.dart';

/// Layar "Perubahan stok berhasil disimpan" dengan ringkasan audit trail.
class MasterSuccessScreen extends StatelessWidget {
  const MasterSuccessScreen(
      {super.key, required this.cart, required this.entry, required this.total});
  final MasterCart cart;
  final AuditEntry entry;
  final int total;

  Widget _row(String l, String v, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
            border: last
                ? null
                : const Border(bottom: BorderSide(color: Color(0xFFE5D9C2)))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l,
              style: const TextStyle(fontSize: 12, color: AppColors.textBrown)),
          const SizedBox(width: 16),
          Expanded(
              child: Text(v,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w800))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final changes = MasterState.instance.audit
        .where((a) => a.id == entry.id)
        .toList()
        .reversed
        .map((a) => '${a.menu} ${a.before} → ${a.after} cup')
        .join('\n');
    final dateShort = 'Senin 02 Okt 2026 · ${entry.time}';
    return Scaffold(
      backgroundColor: masterCream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(children: [
                  const SizedBox(height: 40),
                  Container(
                    width: 108,
                    height: 108,
                    decoration: const BoxDecoration(
                        color: Color(0xFFDDF3E7), shape: BoxShape.circle),
                    child: Center(
                      child: Container(
                        width: 62,
                        height: 62,
                        decoration: const BoxDecoration(
                            color: checkerGreen, shape: BoxShape.circle),
                        child: const Icon(Icons.check,
                            size: 36, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text('Perubahan stok berhasil disimpan',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(
                      'Gerobak ${cart.no} · ${cart.rider}. Checker dan rider sudah mendapat notifikasi.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textBrown, height: 1.35)),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: checkerLine)),
                    child: Column(children: [
                      _row('Perubahan', changes),
                      _row('Kembali ke gudang', '$total cup'),
                      _row('Diubah oleh', entry.who),
                      _row('Waktu', dateShort),
                      _row('Alasan', entry.note),
                      _row('ID audit trail', entry.id, last: true),
                    ]),
                  ),
                ]),
              ),
            ),
            MasterButton('Kembali ke Pengelolaan Stok',
                onTap: () => goMasterTab(context, 1)),
            const SizedBox(height: 10),
            MasterButton('Lihat Riwayat Perubahan',
                outline: true, onTap: () => goMasterTab(context, 2)),
          ]),
        ),
      ),
    );
  }
}
