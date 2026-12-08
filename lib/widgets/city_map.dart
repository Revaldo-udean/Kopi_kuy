import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Peta kota (gambar jalan kuning) dipakai di Beranda & layar pelacakan.
class CityMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFFF1EADB));
    final road = Paint()
      ..color = const Color(0xFFF7DE86)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    final street = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    final r = math.Random(7);
    for (var y = 30.0, i = 0; y < size.height; y += 34, i++) {
      canvas.drawLine(
          Offset(0, y + r.nextDouble() * 14),
          Offset(size.width, y + r.nextDouble() * 22),
          i % 3 == 0 ? road : street);
    }
    for (var i = 0; i < 8; i++) {
      final x = 20.0 + i * (size.width / 7.5);
      canvas.drawLine(
          Offset(x + r.nextDouble() * 20, 0),
          Offset(x + r.nextDouble() * 30 - 10, size.height),
          i % 3 == 1 ? road : street);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Penanda rider di peta: lingkaran + label.
class RiderMarker extends StatelessWidget {
  const RiderMarker(this.label,
      {super.key, this.big = false, this.dark = true, this.onTap});
  final String label;
  final bool big;
  final bool dark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final d = big ? 52.0 : 40.0;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: d,
            height: d,
            decoration: BoxDecoration(
              color: dark ? AppColors.coffeeDark : AppColors.amber,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.white, width: 3),
            ),
            child: Icon(Icons.coffee_outlined,
                color: dark ? AppColors.amber : AppColors.white, size: d * 0.5),
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(10)),
            child: Text(label,
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
