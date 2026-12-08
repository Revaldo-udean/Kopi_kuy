import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Kepala layar kuning: tombol kembali kotak + judul + subjudul.
class FlowHeader extends StatelessWidget {
  const FlowHeader(
      {super.key, required this.title, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.yellow,
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.of(context).padding.top + 10, 16, 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: const Color(0xCCFFF3C0),
                  borderRadius: BorderRadius.circular(14)),
              child:
                  const Icon(Icons.chevron_left, color: AppColors.coffeeDark),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coffeeDark)),
                if (subtitle != null)
                  Text(subtitle!,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.coffeeDark)),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Avatar bulat berinisial (R, F, V, L, BD ...).
class InitialAvatar extends StatelessWidget {
  const InitialAvatar(this.letter,
      {super.key,
      this.color = AppColors.amber,
      this.size = 40,
      this.square = false});
  final String letter;
  final Color color;
  final double size;
  final bool square;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: square ? BorderRadius.circular(size * 0.3) : null,
      ),
      child: Text(letter,
          style: TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w800,
              fontSize: size * 0.4)),
    );
  }
}
