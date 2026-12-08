import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/back_arrow.dart';
import '../../widgets/topo_background.dart';

/// Layar 2: Welcome (header kuning bergelombang + tombol Continue).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rubik = GoogleFonts.rubik();
    final h = MediaQuery.of(context).size.height;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        children: [
          ClipPath(
            clipper: WaveClipper(),
            child: SizedBox(
              height: h * 0.65,
              width: double.infinity,
              child: const TopoBackground(),
            ),
          ),
          const Positioned(top: 0, left: 0, child: BackArrow()),
          Positioned(
            left: 20,
            top: h * 0.68,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome',
                    style: rubik.copyWith(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark)),
                const SizedBox(height: 14),
                Text('Ngopi Jadi Lebih Mudah & Seru',
                    style:
                        rubik.copyWith(fontSize: 15, color: AppColors.black)),
              ],
            ),
          ),
          Positioned(
            right: 20,
            bottom: 60,
            child: GestureDetector(
              onTap: () => Navigator.pushNamed(context, AppRoutes.login),
              child: Row(
                children: [
                  Text('Continue',
                      style: rubik.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.grey)),
                  const SizedBox(width: 18),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                        color: AppColors.black, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_forward,
                        color: AppColors.white, size: 22),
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
