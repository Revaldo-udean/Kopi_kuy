import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../models/cart.dart';
import '../../models/menu_item.dart';
import '../../models/rider_state.dart';
import '../../models/user.dart';
import '../../widgets/back_arrow_title.dart';
import '../../widgets/help_banner.dart';

/// Status Pembayaran: "Pembayaran Berhasil!" + rincian transaksi.
class PaymentStatusScreen extends StatelessWidget {
  const PaymentStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final f = GoogleFonts.plusJakartaSans();
    final now = DateTime.now();
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    final waktu =
        '${now.day} ${bulan[now.month - 1]} ${now.year}, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: SafeArea(
        child: Column(
          children: [
            const BackArrowTitle('Status Pembayaran',
                background: AppColors.headerBg),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -0.6),
                    radius: 0.9,
                    colors: [Color(0xFFF8D95A), AppColors.yellow],
                  ),
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 56, 18, 20),
                  children: [
                    Center(
                      child: Container(
                        width: 135,
                        height: 135,
                        decoration: const BoxDecoration(
                            color: Color(0x33888844), shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: const BoxDecoration(
                              color: Color(0x55558866), shape: BoxShape.circle),
                          alignment: Alignment.center,
                          child: Container(
                            width: 82,
                            height: 82,
                            decoration: const BoxDecoration(
                                color: Color(0xFF00A0B4),
                                shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: const BoxDecoration(
                                  color: Color(0xFF003540),
                                  shape: BoxShape.circle),
                              child: const Icon(Icons.check,
                                  color: Color(0xFF00A0B4), size: 28),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text('Pembayaran Berhasil!',
                        textAlign: TextAlign.center,
                        style: f.copyWith(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy)),
                    const SizedBox(height: 8),
                    Text(
                        'Terima kasih atas pembayarannya,\nSelamat menikmati kopimu',
                        textAlign: TextAlign.center,
                        style: f.copyWith(
                            fontSize: 15,
                            height: 1.4,
                            color: const Color(0xFF3F3F3F))),
                    const SizedBox(height: 26),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF1FD),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFDDE3F5)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('ID TRANSAKSI',
                                  style: f.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                      color: const Color(0xFF374151))),
                              Text('MK-20231024-8821',
                                  style: f.copyWith(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navy)),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Divider(color: Color(0xFFB9C3D0), height: 1),
                          const SizedBox(height: 18),
                          _row(f, 'Metode Pembayaran', 'QRIS', icon: true),
                          const SizedBox(height: 14),
                          _row(f, 'Waktu Pembayaran', waktu),
                          const SizedBox(height: 16),
                          const Divider(color: Color(0xFFB9C3D0), height: 1),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Total Bayar',
                                  style: f.copyWith(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.navy)),
                              Text(rupiah(Cart.instance.payable),
                                  style: f.copyWith(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.coffeeDark)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    ElevatedButton.icon(
                      onPressed: () {
                        // Pesanan ini muncul di aplikasi Rider (Pesanan Online).
                        final c = Cart.instance;
                        if (!c.isEmpty) {
                          RiderState.instance.addOnline(
                              UserProfile.instance.name,
                              c.items.entries
                                  .map((e) => '${e.value}X ${e.key.name}')
                                  .join(', '),
                              c.pointName,
                              c.payable);
                        }
                        Cart.instance.clear();
                        Navigator.pushNamedAndRemoveUntil(
                            context, AppRoutes.home, (r) => false);
                        Navigator.pushNamed(context, AppRoutes.live);
                      },
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('Lihat Detail Pesanan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF006A73),
                        foregroundColor: AppColors.white,
                        minimumSize: const Size.fromHeight(58),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22)),
                        textStyle: f.copyWith(
                            fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const HelpBanner(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(TextStyle f, String l, String r, {bool icon = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(l,
            style: f.copyWith(fontSize: 16, color: const Color(0xFF374151))),
        Row(
          children: [
            if (icon) ...[
              Container(
                width: 34,
                height: 28,
                decoration: BoxDecoration(
                    color: const Color(0xFF3A9BA4),
                    borderRadius: BorderRadius.circular(6)),
                child: const Icon(Icons.qr_code_2,
                    size: 18, color: AppColors.white),
              ),
              const SizedBox(width: 10),
            ],
            Text(r,
                style:
                    f.copyWith(fontSize: 16, color: const Color(0xFF1F2937))),
          ],
        ),
      ],
    );
  }
}
