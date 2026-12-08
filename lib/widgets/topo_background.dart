import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Latar kuning dengan pola garis kontur peta (hiasan halus).
class TopoBackground extends StatelessWidget {
  const TopoBackground({super.key, this.child});
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TopoPainter(),
      child: child,
    );
  }
}

class _TopoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.yellow);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = AppColors.yellowLight.withOpacity(0.55);

    // Beberapa "pulau" kontur berlapis di titik berbeda.
    final centers = <Offset>[
      Offset(size.width * 0.62, size.height * 0.30),
      Offset(size.width * 0.18, size.height * 0.62),
      Offset(size.width * 0.85, size.height * 0.78),
    ];
    for (var c = 0; c < centers.length; c++) {
      for (var ring = 1; ring <= 7; ring++) {
        final path = Path();
        final r = ring * size.width * 0.075;
        for (var a = 0; a <= 360; a += 6) {
          final t = a * math.pi / 180;
          final wobble = 1 +
              0.18 * math.sin(3 * t + c) +
              0.10 * math.cos(5 * t + ring * 0.4);
          final p = centers[c] +
              Offset(math.cos(t) * r * wobble * 1.1, math.sin(t) * r * wobble);
          a == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();
        canvas.drawPath(path, line);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Memotong bagian bawah header kuning menjadi bentuk gelombang.
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final h = size.height;
    final w = size.width;
    return Path()
      ..lineTo(0, h * 0.90)
      ..cubicTo(w * 0.12, h * 0.84, w * 0.30, h * 0.80, w * 0.45, h * 0.90)
      ..cubicTo(w * 0.62, h * 1.02, w * 0.80, h * 1.03, w, h * 0.93)
      ..lineTo(w, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
