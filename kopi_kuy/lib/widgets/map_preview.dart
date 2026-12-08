import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Gambar peta sederhana dengan pin (pengganti peta sungguhan).
class MapPreview extends StatelessWidget {
  const MapPreview({super.key, this.height = 150});
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _Painter())),
            Align(
              alignment: const Alignment(0, -0.2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                        color: AppColors.coffeeDark,
                        borderRadius: BorderRadius.circular(16)),
                    child: const Text('Geser pin',
                        style: TextStyle(
                            color: AppColors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 6),
                  const Icon(Icons.location_on,
                      color: AppColors.amber, size: 42),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFFECE4D6));
    canvas.drawOval(
        Rect.fromLTWH(
            size.width * 0.62, -30, size.width * 0.45, size.height * 0.75),
        Paint()..color = const Color(0xFFD3E6CB));
    final road = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, size.height * 0.25),
        Offset(size.width, size.height * 0.30), road);
    canvas.drawLine(Offset(0, size.height * 0.70),
        Offset(size.width, size.height * 0.52), road);
    canvas.drawLine(Offset(size.width * 0.27, 0),
        Offset(size.width * 0.31, size.height), road);
    canvas.drawLine(Offset(size.width * 0.70, 0),
        Offset(size.width * 0.74, size.height), road);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
