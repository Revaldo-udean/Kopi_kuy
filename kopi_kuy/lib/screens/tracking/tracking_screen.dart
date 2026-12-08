import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/flow_header.dart';

/// Pelacakan: peta rute + perkiraan tiba + langkah status.
class TrackingScreen extends StatelessWidget {
  const TrackingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(child: CustomPaint(painter: _RoutePainter())),
                const Positioned(
                  left: 90,
                  top: 110,
                  child: _Pin(label: 'Bang Dayat', amber: true),
                ),
                const Positioned(
                  right: 50,
                  bottom: 70,
                  child: _Pin(label: 'Lobi Gedung B', amber: false),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(13)),
                          child: const Icon(Icons.chevron_left),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            decoration: const BoxDecoration(
              color: AppColors.creamBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                        color: const Color(0xFFE5D6C0),
                        borderRadius: BorderRadius.circular(3)),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Perkiraan tiba',
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.textBrown)),
                          Text('±6 menit',
                              style: TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.coffeeDark)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 9),
                        decoration: BoxDecoration(
                            color: AppColors.coffeeDark,
                            borderRadius: BorderRadius.circular(20)),
                        child: const Text('Sedang diantar',
                            style: TextStyle(
                                color: AppColors.amber,
                                fontWeight: FontWeight.w800,
                                fontSize: 14)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _stepDot('Diterima', '09.21', 2),
                      _bar(true),
                      _stepDot('Diproses', '09.23', 2),
                      _bar(true),
                      _stepDot('Diantar', '09.30', 1),
                      _bar(false),
                      GestureDetector(
                        onTap: () =>
                            Navigator.pushNamed(context, AppRoutes.rating),
                        child: _stepDot('Selesai', '-', 0),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 10,
                            offset: Offset(0, 3))
                      ],
                    ),
                    child: Row(
                      children: [
                        const InitialAvatar('BD',
                            color: AppColors.coffeeDark,
                            size: 48,
                            square: true),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Bang Dayat',
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.coffeeDark)),
                              Text('Gerobak 503 · ★4,9',
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textBrown)),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () =>
                              Navigator.pushNamed(context, AppRoutes.chat),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                                color: AppColors.amber,
                                borderRadius: BorderRadius.circular(14)),
                            child: const Icon(Icons.chat_bubble_outline,
                                color: AppColors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('1x Citrus Americano',
                          style: TextStyle(
                              fontSize: 15, color: AppColors.textBrown)),
                      Text('Rp10.000',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.coffeeDark)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // state: 2 = selesai, 1 = sedang, 0 = belum
  Widget _stepDot(String l, String t, int state) {
    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: state == 2
                ? AppColors.green
                : state == 1
                    ? AppColors.amber
                    : const Color(0xFFE8E2D8),
          ),
          child: state == 2
              ? const Icon(Icons.check, size: 16, color: AppColors.white)
              : null,
        ),
        const SizedBox(height: 6),
        Text(l,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color:
                    state == 0 ? AppColors.textBrown : AppColors.coffeeDark)),
        Text(t,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textBrown)),
      ],
    );
  }

  Widget _bar(bool done) => Expanded(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 30),
          child: Container(
              height: 3,
              color: done ? AppColors.green : const Color(0xFFE8E2D8)),
        ),
      );
}

class _Pin extends StatelessWidget {
  const _Pin({required this.label, required this.amber});
  final String label;
  final bool amber;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        amber
            ? Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    color: AppColors.amber,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.white, width: 3)),
                child:
                    const Icon(Icons.coffee_outlined, color: AppColors.white),
              )
            : const Icon(Icons.location_on,
                size: 44, color: AppColors.coffeeDark),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
              color: AppColors.white, borderRadius: BorderRadius.circular(10)),
          child: Text(label,
              style:
                  const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class _RoutePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFFECE4D6));
    // sungai
    canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.72, size.width, size.height * 0.2),
        Paint()..color = const Color(0xFFCFE0EE));
    // taman
    canvas.drawOval(
        Rect.fromLTWH(size.width * 0.55, size.height * 0.05, size.width * 0.5,
            size.height * 0.3),
        Paint()..color = const Color(0xFFD3E6CB));
    final road = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, size.height * 0.30),
        Offset(size.width, size.height * 0.38), road);
    canvas.drawLine(Offset(0, size.height * 0.62),
        Offset(size.width, size.height * 0.52), road);
    canvas.drawLine(Offset(size.width * 0.2, 0),
        Offset(size.width * 0.28, size.height), road);
    canvas.drawLine(Offset(size.width * 0.72, 0),
        Offset(size.width * 0.8, size.height), road);
    // rute
    final route = Path()
      ..moveTo(size.width * 0.32, size.height * 0.33)
      ..lineTo(size.width * 0.36, size.height * 0.55)
      ..lineTo(size.width * 0.66, size.height * 0.57)
      ..lineTo(size.width * 0.82, size.height * 0.72);
    canvas.drawPath(
        route,
        Paint()
          ..color = const Color(0xFF5A3A28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
