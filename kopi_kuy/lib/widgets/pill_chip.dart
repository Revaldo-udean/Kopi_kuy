import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Label kecil berbentuk pil (contoh: "Sisa 5", "Selesai", "Aktif").
class PillChip extends StatelessWidget {
  const PillChip(this.text,
      {super.key,
      required this.color,
      required this.background,
      this.size = 12});

  factory PillChip.green(String t) =>
      PillChip(t, color: AppColors.green, background: AppColors.greenBg);
  factory PillChip.red(String t) =>
      PillChip(t, color: AppColors.danger, background: AppColors.dangerBg);

  final String text;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: size, fontWeight: FontWeight.w700)),
    );
  }
}
