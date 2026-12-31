// Retain the existing Flutter Material API until a project-wide SDK
// migration is approved. The replacement package is not installed.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/cart.dart';
import '../models/catalog_snapshot.dart';
import '../models/catalog_state.dart';
import '../models/menu_item.dart';

/// Local assets are presentation-only. Transaction fields come from CAT-V1.
MenuItem catalogMenuItem(CatalogProduct product) {
  MenuItem? visual;

  final visualSku =
      product.sku.toUpperCase().replaceFirst(RegExp(r'^DEMO-'), '');

  for (final candidate in menuItems) {
    if (candidate.effectiveSku == visualSku) {
      visual = candidate;
      break;
    }
  }

  return MenuItem(
    productId: product.id,
    sku: product.sku,
    name: product.name,
    category: product.category,
    price: product.price,
    stock: product.availableQuantity,
    image: visual?.image,
    colors: visual?.colors ?? const [Color(0xFFB8A89A), Color(0xFF78685C)],
  );
}

bool catalogReady(CatalogState state) =>
    state.status == CatalogStatus.ready && state.isFresh;

List<MenuItem> catalogMenuItems(CatalogState state) {
  if (!catalogReady(state)) return const [];

  final snapshot = state.snapshot;
  if (snapshot == null) return const [];

  return snapshot.items.map(catalogMenuItem).toList(growable: false);
}

/// Resolve the current snapshot again at tap time.
/// Never trust metadata captured by an older widget build.
bool addCurrentCatalogProduct(CatalogState state, MenuItem displayed) {
  if (!catalogReady(state)) return false;

  final id = displayed.productId;
  if (id == null) return false;

  final current = state.snapshot?.resolveProduct(
    id: id,
    sku: displayed.effectiveSku,
  );

  if (current == null || !current.isAvailable) return false;

  final item = catalogMenuItem(current);
  final cart = Cart.instance;
  final before = cart.qty(item);

  if (before >= item.stock) return false;

  if (before > 0 && !cart.refreshProductMetadata(item)) {
    return false;
  }

  cart.add(item);
  return cart.qty(item) == before + 1;
}

class CatalogStatusPanel extends StatelessWidget {
  const CatalogStatusPanel({super.key, required this.state});

  final CatalogState state;

  @override
  Widget build(BuildContext context) {
    final busy = state.status == CatalogStatus.loading ||
        state.status == CatalogStatus.refreshing;

    final String message;

    switch (state.status) {
      case CatalogStatus.idle:
        message = 'Katalog belum dimuat';
        break;
      case CatalogStatus.loading:
        message = 'Memuat katalog...';
        break;
      case CatalogStatus.refreshing:
        message = 'Memperbarui katalog...';
        break;
      case CatalogStatus.empty:
        message = 'Belum ada produk tersedia';
        break;
      case CatalogStatus.error:
        message = 'Katalog gagal dimuat';
        break;
      case CatalogStatus.stale:
        message = 'Informasi stok perlu diperbarui';
        break;
      case CatalogStatus.ready:
        message = state.isFresh
            ? 'Katalog terbaru'
            : 'Informasi stok perlu diperbarui';
        break;
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy)
            const CircularProgressIndicator()
          else
            const Icon(Icons.inventory_2_outlined, size: 32),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (!busy)
            TextButton(
              onPressed: () async {
                await state.refresh();
              },
              child: const Text('Muat ulang'),
            ),
        ],
      ),
    );
  }
}
