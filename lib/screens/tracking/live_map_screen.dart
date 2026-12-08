import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../models/nav_state.dart';
import '../../widgets/bottom_nav.dart';
import '../../widgets/city_map.dart';

/// Peta langsung: gerobak sekitar + tombol "Batalkan Pesanan".
class LiveMapScreen extends StatelessWidget {
  const LiveMapScreen({super.key});

  Future<void> _confirmCancel(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x99000000),
      builder: (_) => const _CancelDialog(),
    );
    if (yes == true && context.mounted) {
      Navigator.pushNamed(context, AppRoutes.cancelled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      bottomNavigationBar: BottomNavBar(
        index: 0,
        onTap: (i) {
          mainTab.value = i;
          Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (r) => false);
        },
      ),
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: CityMapPainter())),
          // Penanda rider
          Positioned(
              right: 50,
              top: top + 110,
              child: RiderMarker('Riders · 503',
                  big: true,
                  dark: false,
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.tracking))),
          const Positioned(
              left: 40, top: 300, child: RiderMarker('Riders · 504')),
          const Positioned(
              right: 70, top: 260, child: RiderMarker('Riders · 511')),
          const Positioned(
              right: 80, top: 440, child: RiderMarker('Riders · 513')),
          const Positioned(
              left: 110, top: 470, child: RiderMarker('Riders · 512')),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Container(
              color: AppColors.headerBg.withOpacity(0.96),
              padding: EdgeInsets.fromLTRB(24, top + 8, 20, 10),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Selamat pagi',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textBrown)),
                        Text('Halo, Revaldo',
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.coffeeDark)),
                      ],
                    ),
                  ),
                  Icon(Icons.star_rounded, color: AppColors.amber),
                  Text(' 1.250 poin',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: AppColors.amber)),
                ],
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 28,
            child: GestureDetector(
              onTap: () => _confirmCancel(context),
              child: Container(
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5342B),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x40E5342B),
                        blurRadius: 14,
                        offset: Offset(0, 6))
                  ],
                ),
                child: const Text('Batalkan Pesanan',
                    style: TextStyle(
                        color: AppColors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CancelDialog extends StatelessWidget {
  const _CancelDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                  color: AppColors.dangerBg, shape: BoxShape.circle),
              child: const Icon(Icons.close, color: AppColors.danger, size: 28),
            ),
            const SizedBox(height: 18),
            const Text('Batalkan pesanan?',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.coffeeDark)),
            const SizedBox(height: 8),
            const Text(
                'Kamu belum memilih gerobak dan belum membayar, jadi tidak ada biaya apa pun.',
                style: TextStyle(
                    fontSize: 15, height: 1.4, color: AppColors.textBrown)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                  color: const Color(0xFFFCF3E4),
                  borderRadius: BorderRadius.circular(14)),
              child: const Row(
                children: [
                  Icon(Icons.shopping_cart_outlined,
                      size: 18, color: AppColors.amber),
                  SizedBox(width: 10),
                  Text('Isi keranjang tetap disimpan',
                      style:
                          TextStyle(fontSize: 14, color: AppColors.coffeeDark)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE5342B),
                      foregroundColor: AppColors.white,
                      minimumSize: const Size.fromHeight(52),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      textStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    child: const Text('Ya, Batalkan'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.coffeeDark,
                      minimumSize: const Size.fromHeight(52),
                      side:
                          const BorderSide(color: Color(0xFFE5D6C0), width: 2),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      textStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    child: const Text('Lanjut Pilih'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
