import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';

/// Pesanan dibatalkan (belum dibayar).
class CancelledScreen extends StatelessWidget {
  const CancelledScreen({super.key});

  Widget _row(String l, String r, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l,
                style:
                    const TextStyle(fontSize: 15, color: AppColors.textBrown)),
            Text(r,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: color ?? AppColors.coffeeDark)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            height: 330,
            color: AppColors.yellow,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 30),
                Container(
                  width: 92,
                  height: 92,
                  decoration: const BoxDecoration(
                      color: AppColors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.close,
                      color: AppColors.danger, size: 44),
                ),
                const SizedBox(height: 30),
                const Text('Pesanan dibatalkan',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coffeeDark)),
                const SizedBox(height: 6),
                const Text('Dibatalkan 13 Nov 2026, 12.08',
                    style:
                        TextStyle(fontSize: 14, color: AppColors.coffeeDark)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFF0E2C8)),
                  ),
                  child: Column(
                    children: [
                      _row('Status pembayaran', 'Belum dibayar',
                          color: AppColors.green),
                      _row('Biaya pembatalan', 'Rp0', color: AppColors.green),
                      _row('Gerobak', 'Belum dipilih'),
                      const Divider(color: Color(0xFFF0E2C8)),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Tidak ada uang yang ditarik dari akunmu.',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textBrown)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFCEBC9),
                      borderRadius: BorderRadius.circular(20)),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.shopping_cart_outlined,
                            color: AppColors.amber),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Keranjang masih tersimpan',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.coffeeDark)),
                            Text(
                                '3 item · Rp55.000 · bisa dipesan lagi kapan saja',
                                style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textBrown)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                20, 0, 20, MediaQuery.of(context).padding.bottom + 14),
            child: Column(
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pushNamedAndRemoveUntil(context,
                      AppRoutes.menu, ModalRoute.withName(AppRoutes.home)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E1A17),
                    foregroundColor: AppColors.white,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18)),
                    textStyle: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  child: const Text('Kembali ke Keranjang'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => Navigator.pushNamedAndRemoveUntil(
                      context, AppRoutes.home, (r) => false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.coffeeDark,
                    minimumSize: const Size.fromHeight(56),
                    side: const BorderSide(color: Color(0xFFE5D6C0), width: 2),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18)),
                    textStyle: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  child: const Text('Ke Beranda'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
