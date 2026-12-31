import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../models/cart.dart';
import '../../models/catalog_state.dart';
import '../../services/catalog_service.dart';
import '../../widgets/catalog_presentation.dart';
import '../../models/menu_item.dart';
import '../../widgets/coffee_image.dart';
import '../../widgets/pill_chip.dart';

/// Menu Gerobak Kuy Bareng!: filter Semua / Kopi / Non-kopi + grid menu.
class MenuGerobakScreen extends StatefulWidget {
  const MenuGerobakScreen({super.key, this.catalogState});

  final CatalogState? catalogState;

  @override
  State<MenuGerobakScreen> createState() => _MenuGerobakScreenState();
}

class _MenuGerobakScreenState extends State<MenuGerobakScreen> {
  String _filter = 'Semua';
  String _query = '';
  bool _searching = false;

  CatalogState get _catalog => widget.catalogState ?? sharedCatalogState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _catalog.refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _catalog,
      builder: (context, _) => _buildCatalog(context),
    );
  }

  Widget _buildCatalog(BuildContext context) {
    final products = catalogMenuItems(_catalog);
    final categories = <String>{
      'Semua',
      ...products.map((item) => item.category),
    }.toList();

    final activeFilter = categories.contains(_filter) ? _filter : 'Semua';

    final items = products
        .where((m) =>
            (activeFilter == 'Semua' || m.category == activeFilter) &&
            m.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Stack(children: [
        Column(
          children: [
            _appBar(context),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  await _catalog.refresh();
                },
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final f in categories) ...[
                                    _filterChip(f, activeFilter),
                                    const SizedBox(width: 10),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (catalogReady(_catalog))
                              const Row(
                                children: [
                                  Icon(Icons.refresh,
                                      size: 18, color: AppColors.green),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Tarik ke bawah untuk perbarui stok',
                                      style: TextStyle(
                                        color: AppColors.green,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            const SizedBox(height: 14),
                          ],
                        ),
                      ),
                    ),
                    if (!catalogReady(_catalog))
                      SliverToBoxAdapter(
                        child: CatalogStatusPanel(state: _catalog),
                      )
                    else if (items.isEmpty)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: Text('Tidak ada menu yang cocok'),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                        sliver: SliverGrid.builder(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 14,
                            childAspectRatio: 0.56,
                          ),
                          itemCount: items.length,
                          itemBuilder: (_, i) => _MenuCard(
                            item: items[i],
                            catalog: _catalog,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        Positioned(left: 20, right: 20, bottom: 18, child: _cartBar(context)),
      ]),
    );
  }

  Widget _cartBar(BuildContext context) {
    return ListenableBuilder(
      listenable: Cart.instance,
      builder: (context, _) {
        final cart = Cart.instance;
        if (cart.isEmpty) return const SizedBox.shrink();
        return SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
            decoration: BoxDecoration(
              color: AppColors.coffeeDark,
              borderRadius: BorderRadius.circular(30),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 16,
                    offset: Offset(0, 6))
              ],
            ),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.shopping_cart_outlined,
                        color: AppColors.amber, size: 30),
                    Positioned(
                      right: -8,
                      top: -8,
                      child: Container(
                        width: 18,
                        height: 18,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                            color: AppColors.amber, shape: BoxShape.circle),
                        child: Text('${cart.count}',
                            style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${cart.count} item',
                          style: const TextStyle(
                              color: Color(0xFFEBDCC8), fontSize: 13)),
                      Text(rupiah(cart.total),
                          style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, AppRoutes.cart),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 22, vertical: 14),
                    decoration: BoxDecoration(
                        color: AppColors.amber,
                        borderRadius: BorderRadius.circular(22)),
                    child: const Text('Lihat Keranjang',
                        style: TextStyle(
                            color: AppColors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _appBar(BuildContext context) {
    return Container(
      color: const Color(0xFFF8F7FC),
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 8, 20, 10),
      child: Row(
        children: [
          _squareButton(Icons.chevron_left, () => Navigator.pop(context)),
          const SizedBox(width: 14),
          Expanded(
            child: _searching
                ? TextField(
                    autofocus: true,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Cari menu...',
                      filled: true,
                      fillColor: AppColors.white,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none),
                    ),
                  )
                : const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Menu Gerobak Kuy Bareng!',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.coffeeDark)),
                      Text('Katalog produk',
                          style: TextStyle(
                              fontSize: 12.5, color: AppColors.textBrown)),
                    ],
                  ),
          ),
          const SizedBox(width: 10),
          _squareButton(_searching ? Icons.close : Icons.search, () {
            setState(() {
              _searching = !_searching;
              if (!_searching) _query = '';
            });
          }),
        ],
      ),
    );
  }

  Widget _squareButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(13),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1F000000), blurRadius: 8, offset: Offset(0, 3))
          ],
        ),
        child: Icon(icon, color: AppColors.coffeeDark),
      ),
    );
  }

  Widget _filterChip(String label, String activeFilter) {
    final selected = activeFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _filter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.coffeeDark : AppColors.white,
          borderRadius: BorderRadius.circular(22),
          border: selected ? null : Border.all(color: const Color(0xFFFFE9A0)),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: selected ? AppColors.white : AppColors.coffeeDark)),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.item,
    required this.catalog,
  });

  final MenuItem item;
  final CatalogState catalog;

  @override
  Widget build(BuildContext context) {
    final out = item.soldOut;
    final fade = out ? 0.45 : 1.0;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: out ? const Color(0xFFFCE48A) : AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 3))
        ],
      ),
      child: Opacity(
        opacity: out ? 0.8 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Poster utuh (4:5) supaya tulisan nama menu di foto terlihat.
            AspectRatio(
              aspectRatio: 0.8,
              child: Opacity(
                opacity: fade < 1 ? 0.7 : 1,
                child: SizedBox(
                  width: double.infinity,
                  child: CoffeeImage(
                    image: item.image,
                    colors: item.colors,
                    radius: 18,
                    iconSize: 42,
                    child: Positioned.fill(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: out
                              ? const PillChip('Habis',
                                  color: Color(0xFFC9A63A),
                                  background: Color(0x66FFFFFF))
                              : item.almostOut
                                  ? PillChip.red('Sisa ${item.stock}')
                                  : PillChip.green('Sisa ${item.stock}'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color:
                        out ? const Color(0xFF9C7C2A) : AppColors.coffeeDark)),
            Text(item.category,
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.textBrown)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(rupiah(item.price),
                    style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: out
                            ? const Color(0xFF9C7C2A)
                            : AppColors.coffeeDark)),
                GestureDetector(
                  onTap: out
                      ? null
                      : () {
                          final added = addCurrentCatalogProduct(catalog, item);
                          if (!added) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Stok tidak mencukupi atau katalog perlu diperbarui',
                                ),
                              ),
                            );
                          }
                        },
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color:
                          out ? const Color(0x33FFFFFF) : AppColors.coffeeDark,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child:
                        const Icon(Icons.add, color: AppColors.white, size: 20),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
