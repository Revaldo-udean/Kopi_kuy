import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Bilah menu bawah: Beranda, Riwayat, Obrolan, Akun.
class BottomNavBar extends StatelessWidget {
  const BottomNavBar({super.key, required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    (Icons.access_time, Icons.access_time_filled, 'Riwayat'),
    (Icons.chat_bubble_outline, Icons.chat_bubble, 'Obrolan'),
    (Icons.person_outline, Icons.person, 'Akun'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
              color: Color(0x14000000), blurRadius: 12, offset: Offset(0, -2))
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(index == i ? _items[i].$2 : _items[i].$1,
                            color: index == i
                                ? AppColors.amber
                                : AppColors.textBrown,
                            size: 26),
                        const SizedBox(height: 2),
                        Text(_items[i].$3,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: index == i
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: index == i
                                    ? AppColors.amber
                                    : AppColors.textBrown)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
