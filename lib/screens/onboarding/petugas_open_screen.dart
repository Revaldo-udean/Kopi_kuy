import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/kopi_kuy_logo.dart';
import '../../widgets/sheets.dart';

/// Layar pembuka Aplikasi Petugas (Checker, Admin Kasir, Master).
/// Akun dibuat oleh pemilik, tidak ada daftar mandiri.
class PetugasOpenScreen extends StatelessWidget {
  const PetugasOpenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Stack(children: [
        const Center(child: KopiKuyLogo(size: 110)),
        Positioned(
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).padding.bottom + 28,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            decoration: BoxDecoration(
                color: const Color(0xFFFFF5E4),
                borderRadius: BorderRadius.circular(24)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: const Color(0xFFFBEBD0),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.verified_user_outlined,
                      color: AppColors.orange, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Aplikasi Petugas',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800)),
                    SizedBox(height: 2),
                    Text(
                        'Untuk Checker dan Admin Kasir. Akun dibuat oleh pemilik Kopi Kuy, tidak ada daftar mandiri.',
                        style: TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: AppColors.textBrown)),
                  ]),
                ),
              ]),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(
                      context, AppRoutes.login,
                      arguments: 'petugas'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A1411),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      textStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                  child: const Text('Masuk sebagai Petugas'),
                ),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => snack(context,
                    'Hubungi pemilik Kopi Kuy untuk dibuatkan akun petugas.'),
                child: const Text('Belum punya akun? Hubungi pemilik',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          child: SafeArea(
            child: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
        ),
      ]),
    );
  }
}
