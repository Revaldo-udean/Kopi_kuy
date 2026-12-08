import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/flow_header.dart';
import '../../widgets/sheets.dart';

/// Refund Kuy Bareng!: refund per anggota (sedang diproses / berhasil).
class GroupRefundScreen extends StatelessWidget {
  const GroupRefundScreen({super.key, this.refunded = false});
  final bool refunded;

  @override
  Widget build(BuildContext context) {
    final people = [
      ('R', 'Raehan (kamu)', 'Rp18.000 · sudah bayar', AppColors.amber, true),
      ('F', 'Faiz', 'Rp30.000 · sudah bayar', const Color(0xFF5A3522), true),
      ('L', 'Lutfi', 'Rp33.000 · sudah bayar', const Color(0xFF6B4FC8), true),
      (
        'V',
        'Revaldo',
        'Belum bayar · tidak ada refund',
        AppColors.green,
        false
      ),
    ];
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: Column(
        children: [
          const FlowHeader(
              title: 'Refund Kuy Bareng!',
              subtitle: 'Ruang KUY7Q2 · dibatalkan · 4 anggota'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _card(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                            color: refunded
                                ? AppColors.greenBg
                                : const Color(0xFFFCEBC9),
                            borderRadius: BorderRadius.circular(12)),
                        child: Text(
                            refunded
                                ? 'Refunded · Berhasil'
                                : 'Refund Pending · Diproses',
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: refunded
                                    ? AppColors.green
                                    : AppColors.amberDark)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                          refunded
                              ? 'Bagianmu Rp18.000 kembali'
                              : 'Bagianmu Rp18.000 dikembalikan',
                          style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              color: AppColors.coffeeDark)),
                      const SizedBox(height: 4),
                      Text(
                          refunded
                              ? 'Masuk ke GoPay pada 13 Nov 2026, 14.05.'
                              : 'Ke GoPay (metode bayar asal QRIS). Estimasi paling lambat 1x24 jam.',
                          style: const TextStyle(
                              fontSize: 13.5, color: AppColors.textBrown)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: AppColors.dangerBg,
                      borderRadius: BorderRadius.circular(16)),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          color: AppColors.danger),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Ruang dibatalkan gerobak 503',
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.coffeeDark)),
                            Text('Gerobak tidak sanggup siapkan 6 cup',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.textBrown)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _card(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Refund tiap anggota',
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppColors.coffeeDark)),
                      const Text('Uang kembali ke metode bayar masing-masing',
                          style: TextStyle(
                              fontSize: 12.5, color: AppColors.textBrown)),
                      const SizedBox(height: 12),
                      for (final p in people)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              InitialAvatar(p.$1, color: p.$4, size: 40),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.$2,
                                        style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.coffeeDark)),
                                    Text(p.$3,
                                        style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textBrown)),
                                  ],
                                ),
                              ),
                              if (p.$5)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                      color: refunded
                                          ? AppColors.greenBg
                                          : const Color(0xFFFCEBC9),
                                      borderRadius: BorderRadius.circular(12)),
                                  child: Text(
                                      refunded ? '✓ Kembali' : 'Diproses',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: refunded
                                              ? AppColors.green
                                              : AppColors.amberDark)),
                                )
                              else
                                const Text('—',
                                    style:
                                        TextStyle(color: AppColors.textBrown)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _card(
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total dikembalikan ke 3 anggota',
                          style: TextStyle(
                              fontSize: 13, color: AppColors.textBrown)),
                      Text('Rp81.000',
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: AppColors.coffeeDark)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                refunded
                    ? ElevatedButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.room),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E1A17),
                          foregroundColor: AppColors.white,
                          minimumSize: const Size.fromHeight(56),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18)),
                          textStyle: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        child: const Text('Buat Ruang Baru'))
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
}
