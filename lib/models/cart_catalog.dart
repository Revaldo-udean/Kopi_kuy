import 'cart.dart';
import 'catalog_snapshot.dart';
import 'catalog_state.dart';
import 'menu_item.dart';

enum CartCatalogIssue {
  catalogUnavailable,
  invalidIdentity,
  identityConflict,
  productUnavailable,
  invalidQuantity,
  insufficientStock,
}

class CartCatalogLine {
  const CartCatalogLine({
    required this.item,
    required this.quantity,
    required this.product,
    required this.issue,
  });

  final MenuItem item;
  final int quantity;
  final CatalogProduct? product;
  final CartCatalogIssue? issue;

  bool get isValid => issue == null;

  bool get canIncrease =>
      isValid && product != null && quantity < product!.availableQuantity;

  String? get message {
    switch (issue) {
      case null:
        return null;
      case CartCatalogIssue.catalogUnavailable:
        return 'Stok belum terverifikasi';
      case CartCatalogIssue.invalidIdentity:
        return 'Identitas produk belum valid';
      case CartCatalogIssue.identityConflict:
        return 'Identitas produk tidak cocok';
      case CartCatalogIssue.productUnavailable:
        return 'Produk tidak tersedia';
      case CartCatalogIssue.invalidQuantity:
        return 'Jumlah pesanan tidak valid';
      case CartCatalogIssue.insufficientStock:
        return 'Stok tidak mencukupi';
    }
  }
}

class CartCatalogValidation {
  CartCatalogValidation({
    required this.catalogFresh,
    required List<CartCatalogLine> lines,
  }) : lines = List.unmodifiable(lines);

  final bool catalogFresh;
  final List<CartCatalogLine> lines;

  bool get canCheckout =>
      catalogFresh && lines.isNotEmpty && lines.every((line) => line.isValid);
}

bool isCartCatalogFresh(CatalogState state) =>
    state.isFresh &&
    (state.status == CatalogStatus.ready ||
        state.status == CatalogStatus.empty) &&
    state.snapshot != null;

CartCatalogValidation validateCartCatalog(
  Cart cart,
  CatalogState state,
) {
  final fresh = isCartCatalogFresh(state);
  final snapshot = fresh ? state.snapshot : null;

  final entries = cart.items.entries.toList();
  final idCounts = <String, int>{};
  final skuCounts = <String, int>{};

  for (final entry in entries) {
    final id = entry.key.productId?.toLowerCase();
    final sku = entry.key.effectiveSku;

    if (id != null) {
      idCounts[id] = (idCounts[id] ?? 0) + 1;
    }
    skuCounts[sku] = (skuCounts[sku] ?? 0) + 1;
  }

  final lines = <CartCatalogLine>[];

  for (final entry in entries) {
    final item = entry.key;
    final id = item.productId?.toLowerCase();
    final sku = item.effectiveSku;
    final quantity = entry.value;

    CatalogProduct? product;
    CartCatalogIssue? issue;

    if (quantity <= 0 || quantity > 9007199254740991) {
      issue = CartCatalogIssue.invalidQuantity;
    } else if (id == null || id.isEmpty || sku.isEmpty) {
      issue = CartCatalogIssue.invalidIdentity;
    } else if ((idCounts[id] ?? 0) > 1 || (skuCounts[sku] ?? 0) > 1) {
      issue = CartCatalogIssue.identityConflict;
    } else if (snapshot == null) {
      issue = CartCatalogIssue.catalogUnavailable;
    } else {
      product = snapshot.resolveProduct(id: id, sku: sku);

      if (product == null) {
        final knownId = snapshot.byId[id];
        final knownSku = snapshot.bySku[sku];

        issue = knownId != null || knownSku != null
            ? CartCatalogIssue.identityConflict
            : CartCatalogIssue.productUnavailable;
      } else if (!product.isAvailable) {
        issue = CartCatalogIssue.productUnavailable;
      } else if (quantity > product.availableQuantity) {
        issue = CartCatalogIssue.insufficientStock;
      }
    }

    lines.add(CartCatalogLine(
      item: item,
      quantity: quantity,
      product: product,
      issue: issue,
    ));
  }

  return CartCatalogValidation(
    catalogFresh: fresh,
    lines: lines,
  );
}

/// Synchronize all resolvable cart metadata.
/// Missing or conflicting products remain in the cart, but invalid.
Map<String, int> reconcileCartCatalog(
  Cart cart,
  CatalogState state,
) {
  if (!isCartCatalogFresh(state)) return const {};

  final validation = validateCartCatalog(cart, state);
  final previousPrices = <String, int>{};
  final replacements = <MenuItem>[];

  for (final line in validation.lines) {
    final product = line.product;
    if (product == null) continue;

    final old = line.item;

    if (old.price != product.price) {
      previousPrices[product.id] = old.price;
    }

    replacements.add(MenuItem(
      productId: product.id,
      sku: product.sku,
      name: product.name,
      category: product.category,
      price: product.price,
      stock: product.availableQuantity,
      colors: old.colors,
      image: old.image,
    ));
  }

  cart.reconcileProductMetadata(replacements);

  return Map.unmodifiable(previousPrices);
}
