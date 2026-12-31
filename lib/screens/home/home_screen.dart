import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/gerobak_state.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../models/catalog_state.dart';
import '../../services/catalog_service.dart';
import '../../widgets/catalog_presentation.dart';
import '../../models/menu_item.dart';
import '../../models/user.dart';
import '../../widgets/sheets.dart';
import '../../widgets/coffee_image.dart';
import '../../widgets/pill_chip.dart';

/// Beranda: peta, kartu rider, tombol Antar Kuy / Kuy Bareng!, menu hari ini.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.catalogState});

  final CatalogState? catalogState;

  CatalogState get _catalog => catalogState ?? sharedCatalogState;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBg,
      body: Stack(
        children: [
          // Peta (placeholder gambar)
          const Positioned(
              top: 0, left: 0, right: 0, height: 290, child: _FakeMap()),
          // Isi bisa digulir
          Positioned.fill(
            child: RefreshIndicator(
              onRefresh: () async {
                await _catalog.refresh();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(top: 236),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 10, 0, 24),
                  decoration: const BoxDecoration(
                    color: AppColors.creamBg,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 5,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                              color: const Color(0xFFE5D6C0),
                              borderRadius: BorderRadius.circular(3)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: _riderCard(context),
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: _actionCard(
                                icon: Icons.near_me_outlined,
                                title: 'Antar Kuy',
                                subtitle: 'Ongkos antar Rp0',
                                colors: const [
                                  Color(0xFFDB8E3C),
                                  Color(0xFFB8651B)
                                ],
                                onTap: () {
                                  // Buat pesanan dulu; gerobak dipilih setelah keranjang.
                                  GerobakState.instance.antarKuy = true;
                                  Navigator.pushNamed(context, AppRoutes.menu);
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _actionCard(
                                icon: Icons.group_outlined,
                                title: 'Kuy Bareng!',
                                subtitle: 'Patungan otomatis',
                                colors: const [
                                  Color(0xFF2E1B13),
                                  Color(0xFF4F3320)
                                ],
                                onTap: () {
                                  GerobakState.instance.antarKuy = false;
                                  Navigator.pushNamed(context, AppRoutes.room);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Menu hari ini',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.coffeeDark)),
                            GestureDetector(
                              onTap: () =>
                                  Navigator.pushNamed(context, AppRoutes.menu),
                              child: const Text('Lihat semua',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.amber)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListenableBuilder(
                        listenable: _catalog,
                        builder: (context, _) {
                          final items = catalogMenuItems(_catalog);
                          if (items.isEmpty) {
                            return CatalogStatusPanel(state: _catalog);
                          }
                          return SizedBox(
                            height: 290,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.only(right: 20),
                              itemCount: items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (_, i) =>
                                  _todayCard(context, items[i]),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Header (sapaan, poin, lonceng)
          Positioned(top: 0, left: 0, right: 0, child: _header(context)),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return ListenableBuilder(
        listenable: UserProfile.instance,
        builder: (context, _) => Container(
              color: AppColors.headerBg.withOpacity(0.96),
              padding: EdgeInsets.fromLTRB(
                  24, MediaQuery.of(context).padding.top + 8, 20, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Selamat pagi',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textBrown)),
                        Text('Halo, ${UserProfile.instance.name}',
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.coffeeDark)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => showRewardsSheet(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                          color: AppColors.coffeeDark,
                          borderRadius: BorderRadius.circular(22)),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 18, color: Color(0xFFF2B552)),
                          const SizedBox(width: 6),
                          Text('${UserProfile.instance.pointsText} poin',
                              style: const TextStyle(
                                  color: Color(0xFFF2B552),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                      onTap: () => showNotificationsSheet(context),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x1F000000),
                                blurRadius: 8,
                                offset: Offset(0, 3))
                          ],
                        ),
                        child: const Icon(Icons.notifications_none,
                            color: AppColors.coffeeDark),
                      )),
                ],
              ),
            ));
  }

  Widget _riderCard(BuildContext context) {
    return GestureDetector(
        onTap: () => Navigator.pushNamed(context, AppRoutes.live),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 10,
                  offset: Offset(0, 3))
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: AppColors.coffeeDark,
                    borderRadius: BorderRadius.circular(14)),
                child:
                    const Icon(Icons.coffee_outlined, color: AppColors.amber),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Riders 503',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.coffeeDark)),
                    SizedBox(height: 2),
                    Text('350 m · tiba ±4 menit · ★4,9',
                        style: TextStyle(
                            fontSize: 13, color: AppColors.textBrown)),
                  ],
                ),
              ),
              PillChip.green('Aktif'),
            ],
          ),
        ));
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 108,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: AppColors.white, size: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800)),
                Text(subtitle,
                    style: const TextStyle(
                        color: Color(0xE6FFFFFF), fontSize: 12.5)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _todayCard(BuildContext context, MenuItem m) {
    return GestureDetector(
        onTap: m.soldOut
            ? null
            : () {
                final added = addCurrentCatalogProduct(_catalog, m);
                snack(
                  context,
                  added
                      ? '${m.name} masuk keranjang'
                      : 'Stok tidak mencukupi atau katalog perlu diperbarui',
                );
              },
        child: Container(
          width: 160,
          padding: const EdgeInsets.all(10),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                  aspectRatio: 0.8,
                  child: CoffeeImage(
                      image: m.image, colors: m.colors, radius: 16)),
              const SizedBox(height: 8),
              Text(m.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.coffeeDark)),
              const Spacer(),
              Text(rupiah(m.price),
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.coffeeDark)),
              const SizedBox(height: 4),
              m.soldOut
                  ? PillChip.red('Habis')
                  : m.almostOut
                      ? PillChip.red('Sisa ${m.stock}')
                      : PillChip.green('Sisa ${m.stock}'),
            ],
          ),
        ));
  }
}

/// Peta sederhana (gambar jalan) sebagai pengganti Google Maps.
/// Nanti bisa diganti paket google_maps_flutter atau flutter_map.
class _FakeMap extends StatelessWidget {
  const _FakeMap();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _MapPainter())),
        const Positioned(
            left: 56,
            top: 90,
            child: Text('Gondangdia',
                style: TextStyle(fontSize: 14, color: Color(0xFF4A4A4A)))),
        const Positioned(
            right: 50,
            top: 95,
            child: Text('Cikini',
                style: TextStyle(fontSize: 14, color: Color(0xFF4A4A4A)))),
        Positioned(
          left: 18,
          top: 118,
          child: GestureDetector(
              onTap: () => Navigator.pushNamed(context, AppRoutes.live),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18)),
                child: const Row(
                  children: [
                    Icon(Icons.circle, size: 9, color: AppColors.green),
                    SizedBox(width: 6),
                    Text('Lacak Langsung · 3 dtk lalu',
                        style: TextStyle(
                            color: AppColors.green,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5)),
                  ],
                ),
              )),
        ),
        Positioned(
          right: 56,
          top: 120,
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.amber,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 3),
                ),
                child:
                    const Icon(Icons.coffee_outlined, color: AppColors.white),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(10)),
                child: const Text('Riders · 503',
                    style:
                        TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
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
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    final r = math.Random(7);
    for (var i = 0; i < 9; i++) {
      final y = 30.0 + i * 34;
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
