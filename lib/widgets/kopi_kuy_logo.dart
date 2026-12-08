import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_colors.dart';

/// Logo "kopi kuy!" dibuat dari teks (garis tepi hitam + isi putih/merah).
/// Kalau kamu punya file logo asli (PNG/SVG), taruh di assets/images/logo.png
/// lalu ganti widget ini dengan Image.asset('assets/images/logo.png').
class KopiKuyLogo extends StatelessWidget {
  const KopiKuyLogo({super.key, this.size = 90});

  /// Tinggi huruf. Logo di splash = 90, di login (kotak kecil) = 28.
  final double size;

  Widget _word(String text, Color fill) {
    final style = GoogleFonts.baloo2(
      fontSize: size,
      fontWeight: FontWeight.w800,
      height: 0.85,
      letterSpacing: -size * 0.02,
    );
    return Stack(
      children: [
        Text(
          text,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = size * 0.22
              ..strokeJoin = StrokeJoin.round
              ..color = AppColors.black,
          ),
        ),
        Text(text, style: style.copyWith(color: fill)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _word('kopi', AppColors.white),
        _word('kuy!', AppColors.red),
      ],
    );
  }
}
