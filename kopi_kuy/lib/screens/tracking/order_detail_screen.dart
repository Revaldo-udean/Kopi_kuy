import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/sheets.dart';
import '../../widgets/flow_header.dart';

/// Detail Pesanan dengan status refund (sedang diproses / sudah kembali).
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, this.refunded = false});
  final bool refunded;

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('Pesanan dibatalkan', '12.10', true),
      ('Refund diajukan otomatis', '12.10', true),
      (
        'Diproses penyedia bayar',
        refunded ? '13.40' : 'Sedang berjalan',
        refunded
      ),
      (
        'Dana Dikembalikan',
        refunded ? '14.02' : 'Maks. 14 Nov, 12.20',
        refunded
      ),
    ];
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: Column(
        children: [
          const FlowHeader(
              title: 'Detail Pesanan',
              subtitle: 'KK-0291 · Antar Kuy · Lobi Gedung B'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              children: [
                _card(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _tag(
                          refunded
                              ? 'Refunded · Berhasil'
                              : 'Refund Pending · Diproses',
                          refunded),
                      const SizedBox(height: 8),
                      Text(
                          refunded
                              ? 'Rp52.000 sudah kembali'
                              : 'Rp52.000 sedang dikembalikan',
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.coffeeDark)),
                      const SizedBox(height: 4),
                      Text(
                          refunded
                              ? 'Masuk ke GoPay (metode bayar asal) pada 13 Nov 2026, 14.02.'
                              : 'Ke GoPay (metode bayar asal QRIS). Estimasi paling lambat 1x24 jam.',
                          style: const TextStyle(
                              fontSize: 13.5, color: AppColors.textBrown)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _warning(
                    'Dibatalkan gerobak 503', 'Stok habis setelah kamu bayar'),
                const SizedBox(height: 12),
                _card(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Status refund',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.coffeeDark)),
                      const SizedBox(height: 14),
                      for (var i = 0; i < steps.length; i++)
                        _step(steps[i].$1, steps[i].$2, steps[i].$3,
                            last: i == steps.length - 1,
                            current:
                                !steps[i].$3 && (i == 0 || steps[i - 1].$3)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _card(
                  Column(
                    children: [
                      _line('2x Kopi Susu Gula Aren', 'Rp36.000'),
                      const SizedBox(height: 6),
                      _line('1x Cokelat Dingin', 'Rp16.000'),
                      const Divider(color: Color(0xFFF0E2C8)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total refund',
                              style: TextStyle(
                                  fontSize: 15, color: AppColors.coffeeDark)),
                          Text('Rp52.000',
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.coffeeDark)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                refunded
                    ? ElevatedButton(
                        onPressed: () => Navigator.pushNamed(
                            context, AppRoutes.menu),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E1A17),
                          foregroundColor: AppColors.white,
                          minimumSize: const Size.fromHeight(56),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18)),
                          textStyle: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        child: const Text('Pesan Lagi'))
                    : OutlinedButton(
                        onPressed: () => showHelpSheet(context),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.white,
                          foregroundColor: AppColors.coffeeDark,
                          minimumSize: const Size.fromHeight(56),
                          side: const BorderSide(
                              color: Color(0xFFE5D6C0), width: 2),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18)),
                          textStyle: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        child: const Text('Hubungi Bantuan')),
                const SizedBox(height: 10),
                const Center(
                  child: Text(
                      'No. refund RF-0291-01 · kamu akan dapat notifikasi saat dana masuk.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.textBrown)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFF0E2C8)),
        ),
        child: child,
      );

  Widget _tag(String t, bool ok) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
            color: ok ? AppColors.greenBg : const Color(0xFFFCEBC9),
            borderRadius: BorderRadius.circular(12)),
        child: Text(t,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: ok ? AppColors.green : AppColors.amberDark)),
      );

  Widget _warning(String t, String sub) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
            color: AppColors.dangerBg, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.danger),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.coffeeDark)),
                  Text(sub,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textBrown)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _line(String l, String r) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l,
              style:
                  const TextStyle(fontSize: 14, color: AppColors.coffeeDark)),
          Text(r,
              style:
                  const TextStyle(fontSize: 14, color: AppColors.coffeeDark)),
        ],
      );

  Widget _step(String t, String time, bool done,
      {required bool last, required bool current}) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done
                      ? AppColors.green
                      : (current ? AppColors.amber : const Color(0xFFE8E2D8)),
                ),
                child: done
                    ? const Icon(Icons.check, size: 16, color: AppColors.white)
                    : (current
                        ? const Center(
                            child: Icon(Icons.circle,
                                size: 9, color: AppColors.white))
                        : null),
              ),
              if (!last)
                Expanded(
                    child: Container(
                        width: 2,
                        color:
                            done ? AppColors.green : const Color(0xFFE8E2D8))),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                      child: Text(t,
                          style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              color: done || current
                                  ? AppColors.coffeeDark
                                  : AppColors.textBrown))),
                  const SizedBox(width: 8),
                  Text(time,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              current ? FontWeight.w700 : FontWeight.w400,
                          color: current
                              ? AppColors.amberDark
                              : AppColors.textBrown)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
