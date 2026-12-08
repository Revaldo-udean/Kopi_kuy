import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Logo Google "G" empat warna, digambar dengan kode (tanpa file gambar).
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 22});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _GoogleLogoPainter());
}

class _GoogleLogoPainter extends CustomPainter {
  static const _blue = Color(0xFF4285F4);
  static const _red = Color(0xFFEA4335);
  static const _yellow = Color(0xFFFBBC05);
  static const _green = Color(0xFF34A853);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.2;
    final rect = Rect.fromCircle(
        center: Offset(s / 2, s / 2), radius: s / 2 - stroke / 2);

    void arc(Color c, double fromDeg, double sweepDeg) {
      canvas.drawArc(
        rect,
        fromDeg * math.pi / 180,
        sweepDeg * math.pi / 180,
        false,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt,
      );
    }

    arc(_red, 215, 100); // atas
    arc(_yellow, 135, 80); // kiri
    arc(_green, 45, 90); // bawah
    arc(_blue, 0, 45); // kanan bawah

    // Garis datar biru di tengah
    canvas.drawRect(
      Rect.fromLTWH(s / 2, s / 2 - stroke / 2, s / 2 - 0.5, stroke),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
