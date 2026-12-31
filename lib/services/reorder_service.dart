import '../models/cart.dart';
import '../models/catalog_state.dart';
import '../models/menu_item.dart';
import '../widgets/catalog_presentation.dart';
import 'checkout_preflight.dart';

typedef ReorderLine = ({
  String productId,
  String sku,
  int quantity,
});

enum ReorderBlockReason {
  busy,
  invalidSession,
  sessionChanged,
  cartChanged,
  invalidHistory,
  catalogUnavailable,
  identityConflict,
  productUnavailable,
  insufficientStock,
  cancelled,
}

class ReorderBlocked implements Exception {
  const ReorderBlocked(this.reason);

  final ReorderBlockReason reason;
}

class ReorderResult {
  ReorderResult({
    required List<(MenuItem, int)> items,
  }) : items = List.unmodifiable(items);

  final List<(MenuItem, int)> items;

  int get quantity => items.fold(0, (total, line) => total + line.$2);

  int get subtotal =>
      items.fold(0, (total, line) => total + line.$1.price * line.$2);
}

class ReorderService {
  ReorderService({
    required this.cart,
    required this.catalog,
    required this.readToken,
    required this.isActive,
  });

  final Cart cart;
  final CatalogState catalog;
  final CheckoutTokenReader readToken;
  final bool Function() isActive;

  bool _busy = false;

  bool get isBusy => _busy;

  static final RegExp _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  void _validateHistory(List<ReorderLine> lines) {
    if (lines.isEmpty || lines.length > 100) {
      throw const ReorderBlocked(
        ReorderBlockReason.invalidHistory,
      );
    }

    final ids = <String>{};
    final skus = <String>{};

    for (final line in lines) {
      if (!_uuid.hasMatch(line.productId) ||
          line.sku.isEmpty ||
          line.sku.trim() != line.sku ||
          line.sku.length > 64 ||
          line.quantity <= 0 ||
          line.quantity > 9007199254740991 ||
          !ids.add(line.productId.toLowerCase()) ||
          !skus.add(line.sku)) {
        throw const ReorderBlocked(
          ReorderBlockReason.invalidHistory,
        );
      }
    }
  }

  Future<String?> _readSession() async {
    try {
      return await readToken();
    } catch (_) {
      throw const ReorderBlocked(
        ReorderBlockReason.invalidSession,
      );
    }
  }

  Future<ReorderResult> reorder(
    List<ReorderLine> history, {
    required String expectedSession,
  }) async {
    if (_busy) {
      throw const ReorderBlocked(ReorderBlockReason.busy);
    }

    _busy = true;

    final fingerprint = checkoutDemandFingerprint(cart);
    var demandChanged = false;

    void observeCart() {
      if (checkoutDemandFingerprint(cart) != fingerprint) {
        demandChanged = true;
      }
    }

    void assertUnchanged() {
      if (!isActive()) {
        throw const ReorderBlocked(
          ReorderBlockReason.cancelled,
        );
      }

      if (demandChanged || checkoutDemandFingerprint(cart) != fingerprint) {
        throw const ReorderBlocked(
          ReorderBlockReason.cartChanged,
        );
      }
    }

    cart.addListener(observeCart);

    try {
      final lines = List<ReorderLine>.unmodifiable(history);

      _validateHistory(lines);
      assertUnchanged();

      final token = await _readSession();

      assertUnchanged();

      if (token == null ||
          token.trim().isEmpty ||
          expectedSession.trim().isEmpty) {
        throw const ReorderBlocked(
          ReorderBlockReason.invalidSession,
        );
      }

      if (token != expectedSession) {
        throw const ReorderBlocked(
          ReorderBlockReason.sessionChanged,
        );
      }

      final refreshed = await catalog.refresh();

      assertUnchanged();

      if (!refreshed || !catalogReady(catalog)) {
        throw const ReorderBlocked(
          ReorderBlockReason.catalogUnavailable,
        );
      }

      final snapshot = catalog.snapshot;

      if (snapshot == null) {
        throw const ReorderBlocked(
          ReorderBlockReason.catalogUnavailable,
        );
      }

      final replacements = <(MenuItem, int)>[];

      for (final line in lines) {
        final product = snapshot.resolveProduct(
          id: line.productId,
          sku: line.sku,
        );

        if (product == null) {
          final knownId = snapshot.byId[line.productId.toLowerCase()];
          final knownSku = snapshot.bySku[line.sku];

          throw ReorderBlocked(
            knownId != null || knownSku != null
                ? ReorderBlockReason.identityConflict
                : ReorderBlockReason.productUnavailable,
          );
        }

        if (!product.isAvailable) {
          throw const ReorderBlocked(
            ReorderBlockReason.productUnavailable,
          );
        }

        if (line.quantity > product.availableQuantity) {
          throw const ReorderBlocked(
            ReorderBlockReason.insufficientStock,
          );
        }

        replacements.add((
          catalogMenuItem(product),
          line.quantity,
        ));
      }

      final currentToken = await _readSession();

      assertUnchanged();

      if (currentToken != token) {
        throw const ReorderBlocked(
          ReorderBlockReason.sessionChanged,
        );
      }

      if (!catalogReady(catalog) || !identical(catalog.snapshot, snapshot)) {
        throw const ReorderBlocked(
          ReorderBlockReason.catalogUnavailable,
        );
      }

      // Construct the complete result before mutating the cart.
      final result = ReorderResult(items: replacements);

      // No asynchronous boundary between final validation and commit.
      // Cart.fill invalidates the previous checkout key and emits one
      // notification after replacing all items.
      cart.replaceAuthoritativeDemand(replacements);

      return result;
    } finally {
      cart.removeListener(observeCart);
      _busy = false;
    }
  }
}
