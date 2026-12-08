import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/kopi_kuy_logo.dart';

/// Layar 1: Logo + kartu izin lokasi.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final inter = GoogleFonts.interTextTheme();
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Column(
        children: [
          const Expanded(child: Center(child: KopiKuyLogo(size: 92))),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
            decoration: const BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(36),
                topRight: Radius.circular(36),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.iconBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.location_on_outlined,
                            color: AppColors.orange, size: 24),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Izinkan lokasi kamu',
                                style: inter.titleMedium!.copyWith(
                                  color: AppColors.brown,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                )),
                            const SizedBox(height: 4),
                            Text(
                              'Lokasi dipakai untuk melihat gerobak terdekat '
                              'dan menentukan Titik Antar. Notifikasi dipakai '
                              'untuk kabar pesanan.',
                              style: inter.bodyMedium!.copyWith(
                                color: AppColors.brownSoft,
                                fontSize: 13.5,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.orange.withOpacity(0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.welcome),
                        icon: const Icon(Icons.location_on_outlined, size: 20),
                        label: const Text('Izinkan Lokasi'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.black,
                          foregroundColor: AppColors.white,
                          elevation: 0,
                          textStyle: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.welcome),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Lihat menu dulu',
                            style: TextStyle(
                                color: AppColors.brown,
                                fontWeight: FontWeight.w700,
                                fontSize: 15)),
                        SizedBox(width: 6),
                        Icon(Icons.chevron_right,
                            color: AppColors.brown, size: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
