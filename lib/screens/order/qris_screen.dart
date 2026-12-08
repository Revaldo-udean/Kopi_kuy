import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../models/cart.dart';
import '../../models/menu_item.dart';
import '../../widgets/back_arrow_title.dart';
import '../../widgets/help_banner.dart';
import '../../widgets/sheets.dart';

/// Pembayaran QRIS: kode QR, hitung mundur, nominal terkunci.
class QrisScreen extends StatefulWidget {
  const QrisScreen({super.key});

  @override
  State<QrisScreen> createState() => _QrisScreenState();
}

class _QrisScreenState extends State<QrisScreen> {
  int _seconds = 9 * 60 + 12;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_seconds > 0) setState(() => _seconds--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _clock {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final f = GoogleFonts.plusJakartaSans();
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: SafeArea(
        child: Column(
          children: [
            const BackArrowTitle('Pembayaran Qris',
                background: AppColors.headerBg),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x26000000),
                            blurRadius: 16,
                            offset: Offset(0, 6))
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('QRIS',
                                style: f.copyWith(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.coffeeDark)),
                            Flexible(child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                  color: const Color(0xFFFCF0DC),
                                  borderRadius: BorderRadius.circular(20)),
                              child: Row(
                                children: [
                                  const Icon(Icons.access_time,
                                      size: 16, color: AppColors.amberDark),
                                  const SizedBox(width: 6),
                                  Text(_clock,
                                      style: f.copyWith(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.amberDark)),
                                ],
                              ),
                            )),
                          ],
                        ),
                        const SizedBox(height: 16),
                        FittedBox(fit: BoxFit.scaleDown, child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                                color: const Color(0xFFF3E4CC), width: 2),
                          ),
                          child: SizedBox(
                            width: 210,
                            height: 210,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                CustomPaint(
                                    size: const Size.square(210),
                                    painter: _QrPainter()),
                                Container(
                                  width: 50,
                                  height: 50,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                      color: AppColors.amber,
                                      borderRadius: BorderRadius.circular(10)),
                                  child: Text('503',
                                      style: f.copyWith(
                                          color: AppColors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800)),
                                ),
                              ],
                            ),
                          ),
                        )),
                        const SizedBox(height: 14),
                        Text('Nominal terkunci',
                            style: f.copyWith(
                                fontSize: 14, color: AppColors.textBrown)),
                        Text(rupiah(Cart.instance.payable),
                            style: f.copyWith(
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                                color: AppColors.coffeeDark)),
                        Text('Kopi Kuy · Gerobak 503 · Bang Dayat',
                            style: f.copyWith(
                                fontSize: 13.5, color: AppColors.textBrown)),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                              color: const Color(0xFFFCF0DC),
                              borderRadius: BorderRadius.circular(14)),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.circle,
                                  size: 11, color: AppColors.amber),
                              const SizedBox(width: 10),
                              Text('Menunggu konfirmasi',
                                  style: f.copyWith(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.amberDark)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => snack(context,
                        'Gambar QRIS ${rupiah(Cart.instance.payable)} disimpan (simulasi)'),
                    icon: const Icon(Icons.download, size: 20),
                    label: const Text('Simpan Gambar QRIS'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.white,
                      foregroundColor: const Color(0xFF5A3522),
                      minimumSize: const Size.fromHeight(54),
                      side:
                          const BorderSide(color: Color(0xFFFFE9A0), width: 2),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22)),
                      textStyle:
                          f.copyWith(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.status),
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('Lihat Detail Pesanan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF006A73),
                      foregroundColor: AppColors.white,
                      minimumSize: const Size.fromHeight(56),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22)),
                      textStyle:
                          f.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const HelpBanner(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gambar QR sederhana (hiasan, bukan kode QR sungguhan).
class _QrPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const n = 25;
    final cell = size.width / n;
    final dark = Paint()..color = AppColors.coffeeDark;
    final rnd = math.Random(503);

    bool inFinder(int x, int y) =>
        (x < 8 && y < 8) || (x > n - 9 && y < 8) || (x < 8 && y > n - 9);

    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (inFinder(x, y)) continue;
        if (rnd.nextDouble() < 0.5) {
          canvas.drawRect(
              Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5), dark);
        }
      }
    }
    void finder(int ox, int oy) {
      canvas.drawRect(
          Rect.fromLTWH(ox * cell, oy * cell, 7 * cell, 7 * cell), dark);
      canvas.drawRect(
          Rect.fromLTWH((ox + 1) * cell, (oy + 1) * cell, 5 * cell, 5 * cell),
          Paint()..color = AppColors.white);
      canvas.drawRect(
          Rect.fromLTWH((ox + 2) * cell, (oy + 2) * cell, 3 * cell, 3 * cell),
          dark);
    }

    finder(0, 0);
    finder(n - 7, 0);
    finder(0, n - 7);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
