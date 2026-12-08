import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../models/cart.dart';
import '../../models/menu_item.dart';
import '../../widgets/back_arrow_title.dart';
import '../../widgets/coffee_image.dart';
import '../../widgets/sheets.dart';

/// Metode Pembayaran: ringkasan pesanan, kupon, total, pilihan QRIS, Place Order.
class PaymentMethodScreen extends StatelessWidget {
  const PaymentMethodScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final f = GoogleFonts.plusJakartaSans();
    final cart = Cart.instance;
    final line = Container(height: 1.5, color: const Color(0x55704A00));
    return ListenableBuilder(
      listenable: cart,
      builder: (context, _) => Scaffold(
      backgroundColor: AppColors.yellow,
      body: SafeArea(
        child: Column(
          children: [
            const BackArrowTitle('Metode Pembayaran'),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: line),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                children: [
                  for (final e in cart.items.entries)
                    _itemRow(context, f, e.key, e.value),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () => showCouponSheet(context),
                    child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                        color: const Color(0x66FFFFFF),
                        borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        const Icon(Icons.local_offer_outlined,
                            color: AppColors.white, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(cart.coupon == null ? 'Available Coupons' : 'Kupon ${cart.coupon!.code} dipakai',
                              style: f.copyWith(
                                  fontSize: 16, color: AppColors.white)),
                        ),
                        const Icon(Icons.chevron_right, color: AppColors.white),
                      ],
                    ),
                  )),
                  const SizedBox(height: 40),
                  line,
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 28, 8, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total Pembayaran',
                            style: f.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.6,
                                color: AppColors.coffeeDark)),
                        const SizedBox(height: 4),
                        Text(rupiah(cart.payable),
                            style: f.copyWith(
                                fontSize: 44,
                                fontWeight: FontWeight.w800,
                                color: AppColors.coffeeDark)),
                        const SizedBox(height: 10),
                        Container(height: 1, color: const Color(0x33FFFFFF)),
                        const SizedBox(height: 14),
                        Text('Termasuk biaya layanan & pajak',
                            style: f.copyWith(
                                fontSize: 14, color: AppColors.coffeeDark)),
                        if (cart.discount > 0) ...[
                          const SizedBox(height: 6),
                          Text(
                              'Kupon ${cart.coupon!.code}: -${rupiah(cart.discount)} dari ${rupiah(cart.total)}',
                              style: f.copyWith(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.coffeeDark)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 50),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFB9C3D0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.qr_code_scanner,
                            size: 44, color: AppColors.black),
                        const SizedBox(width: 18),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('QRIS',
                                style: f.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy)),
                            Text('Instan & Mudah',
                                style: f.copyWith(
                                    fontSize: 15,
                                    color: const Color(0xFF6B7280))),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, AppRoutes.qris),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E1A17),
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    textStyle:
                        f.copyWith(fontSize: 20, fontWeight: FontWeight.w500),
                  ),
                  child: const Text('Place Order'),
                ),
              ),
            ),
          ],
        ),
      ),
    )
    );
  }

  Widget _itemRow(BuildContext context, TextStyle f, MenuItem m, int qty) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 6,
                    offset: Offset(0, 3))
              ],
            ),
            child: SizedBox(
                width: 76,
                height: 76,
                child: CoffeeImage(image: m.image, colors: m.colors, radius: 10, iconSize: 32)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.name,
                    style: f.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.white)),
                const SizedBox(height: 8),
                Text(m.category == 'Kopi' ? 'Ice' : 'Regular',
                    style: f.copyWith(
                        fontSize: 15, color: const Color(0xCCFFFFFF))),
                const SizedBox(height: 6),
                Text('${qty}x',
                    style: f.copyWith(
                        fontSize: 15, color: const Color(0xCCFFFFFF))),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Text('Edit',
                style: f.copyWith(
                    fontSize: 14,
                    color: AppColors.white,
                    decoration: TextDecoration.underline)),
          ),
        ],
      ),
    );
  }
}
