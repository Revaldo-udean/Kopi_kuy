import 'package:flutter/material.dart';

import '../core/routes/app_routes.dart';
import '../core/theme/app_colors.dart';

/// Tombol kembali kecil (bulat) untuk layar yang desainnya tidak punya tombol kembali.
class BackArrow extends StatelessWidget {
  const BackArrow({super.key, this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 0, 0),
        child: GestureDetector(
          onTap: onTap ??
              () {
                // Kalau ada halaman sebelumnya, kembali. Kalau tidak (misalnya
                // setelah restart atau Keluar), arahkan ke layar Welcome.
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  Navigator.of(context).pushReplacementNamed(AppRoutes.welcome);
                }
              },
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.white.withOpacity(0.85),
              shape: BoxShape.circle,
            ),
            child:
                const Icon(Icons.arrow_back, color: AppColors.black, size: 22),
          ),
        ),
      ),
    );
  }
}
