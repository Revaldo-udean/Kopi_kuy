import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/back_arrow.dart';
import '../../widgets/topo_background.dart';

/// Layar 2: Welcome (header kuning bergelombang, slider teks, tombol Continue).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rubik = GoogleFonts.rubik();
    final h = MediaQuery.of(context).size.height;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SizedBox.expand(
        child: Stack(
        children: [
          ClipPath(
            clipper: WaveClipper(),
            child: SizedBox(
              height: h * 0.65,
              width: double.infinity,
              child: const TopoBackground(),
            ),
          ),
          const Positioned(top: 0, left: 0, child: BackArrow()),
          // Slider teks: saat digeser, teks memudar (fade out) mengikuti geseran.
          Positioned(
            left: 0,
            right: 0,
            top: h * 0.68,
            height: 150,
            child: _FadeSlider(style: rubik),
          ),
          Positioned(
            left: 20,
            bottom: 66,
            child: GestureDetector(
              onTap: () => Navigator.pushNamed(context, AppRoutes.petugas),
              child: Text('Aplikasi Petugas',
                  style: rubik.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      color: AppColors.grey)),
            ),
          ),
          Positioned(
            right: 20,
            bottom: 60,
            child: GestureDetector(
              onTap: () => Navigator.pushNamed(context, AppRoutes.login),
              child: Row(
                children: [
                  Text('Continue',
                      style: rubik.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.grey)),
                  const SizedBox(width: 18),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                        color: AppColors.black, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_forward,
                        color: AppColors.white, size: 22),
                  ),
                ],
              ),
            ),
          ),
        ],
        ),
      ),
    );
  }
}

class _Slide {
  const _Slide(this.title, this.sub);
  final String title, sub;
}

const _slides = [
  _Slide('Welcome', 'Ngopi Jadi Lebih Mudah & Seru'),
  _Slide('Antar Kuy', 'Pesan kopi, rider datang ke titik kamu'),
  _Slide('Kuy Bareng!', 'Patungan otomatis bareng teman'),
];

/// PageView dengan teks yang memudar sesuai posisi geseran (bukan saat berhenti saja).
class _FadeSlider extends StatefulWidget {
  const _FadeSlider({required this.style});
  final TextStyle style;

  @override
  State<_FadeSlider> createState() => _FadeSliderState();
}

class _FadeSliderState extends State<_FadeSlider> {
  final _c = PageController();
  double _page = 0;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (_c.hasClients && _c.page != null) {
        setState(() => _page = _c.page!);
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        // Mouse (Chrome di laptop) juga bisa menggeser, bukan hanya sentuhan.
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse}),
          child: PageView.builder(
          controller: _c,
          itemCount: _slides.length,
          itemBuilder: (context, i) {
            final d = (_page - i).clamp(-1.0, 1.0);
            // Makin jauh dari halaman aktif, makin transparan.
            final opacity = (1 - d.abs() * 1.6).clamp(0.0, 1.0);
            return Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(d * 40, 0),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_slides[i].title,
                          style: widget.style.copyWith(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark)),
                      const SizedBox(height: 14),
                      Text(_slides[i].sub,
                          style: widget.style
                              .copyWith(fontSize: 15, color: AppColors.black)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(left: 20),
        child: Row(children: [
          for (var i = 0; i < _slides.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 6),
              width: (_page.round() == i) ? 22 : 8,
              height: 8,
              decoration: BoxDecoration(
                  color: (_page.round() == i)
                      ? AppColors.black
                      : AppColors.grey.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(4)),
            ),
        ]),
      ),
    ]);
  }
}
