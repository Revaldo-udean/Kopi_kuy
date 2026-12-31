import 'dart:convert';

import '../models/cart.dart';
import '../models/cart_catalog.dart';
import '../models/catalog_state.dart';
import 'catalog_service.dart';

typedef CheckoutTokenReader = Future<String?> Function();
typedef CheckoutEligibilityLoader = Future<CatalogEligibilitySnapshot> Function(
    Map<String, int>);

enum CheckoutBlockReason {
  invalidSession,
  sessionChanged,
  cartChanged,
  channelChanged,
  catalogUnavailable,
  invalidCart,
  eligibilityUnavailable,
  noEligiblePushcart,
  cancelled,
}

class CheckoutBlocked implements Exception {
  const CheckoutBlocked(this.reason);

  final CheckoutBlockReason reason;
}

class CheckoutPreflightResult {
  CheckoutPreflightResult({
    required this.token,
    required this.channel,
    required this.fingerprint,
    required Map<String, int> demand,
    required Map<String, String> productIds,
    required this.eligibility,
  })  : demand = Map.unmodifiable(demand),
        productIds = Map.unmodifiable(productIds);

  final String token;
  final String channel;
  final String fingerprint;
  final Map<String, int> demand;
  final Map<String, String> productIds;
  final CatalogEligibilitySnapshot eligibility;
}

String checkoutDemandFingerprint(Cart cart) {
  final lines = cart.items.entries
      .map((entry) => [
            entry.key.productId?.toLowerCase(),
            entry.key.effectiveSku,
            entry.value,
          ])
      .toList()
    ..sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));

  return jsonEncode({
    'items': lines,
    'pointName': cart.pointName,
    'pointAddress': cart.pointAddress,
    'note': cart.note,
    'couponCode': cart.coupon?.code,
  });
}

class CheckoutPreflight {
  CheckoutPreflight({
    required this.cart,
    required this.catalog,
    required this.readToken,
    required this.loadEligibility,
    required this.readChannel,
    required this.isActive,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Cart cart;
  final CatalogState catalog;
  final CheckoutTokenReader readToken;
  final CheckoutEligibilityLoader loadEligibility;
  final String Function() readChannel;
  final bool Function() isActive;
  final DateTime Function() _clock;

  void _assertUnchanged(String fingerprint, String channel) {
    if (!isActive()) {
      throw const CheckoutBlocked(CheckoutBlockReason.cancelled);
    }

    if (readChannel() != channel) {
      throw const CheckoutBlocked(CheckoutBlockReason.channelChanged);
    }

    if (checkoutDemandFingerprint(cart) != fingerprint) {
      throw const CheckoutBlocked(CheckoutBlockReason.cartChanged);
    }
  }

  Future<String?> _readSession() async {
    try {
      return await readToken();
    } catch (_) {
      throw const CheckoutBlocked(CheckoutBlockReason.invalidSession);
    }
  }

  Future<void> _assertSession(
    String token,
    String fingerprint,
    String channel,
  ) async {
    final current = await _readSession();

    _assertUnchanged(fingerprint, channel);

    if (current != token) {
      throw const CheckoutBlocked(CheckoutBlockReason.sessionChanged);
    }
  }

  Map<String, int> _validatedDemand() {
    if (!catalog.canCheckout) {
      throw const CheckoutBlocked(
        CheckoutBlockReason.catalogUnavailable,
      );
    }

    if (!validateCartCatalog(cart, catalog).canCheckout) {
      throw const CheckoutBlocked(CheckoutBlockReason.invalidCart);
    }

    final demand = <String, int>{};

    for (final entry in cart.items.entries) {
      final sku = entry.key.effectiveSku;

      if (entry.key.productId == null ||
          sku.isEmpty ||
          entry.value <= 0 ||
          demand.containsKey(sku)) {
        throw const CheckoutBlocked(CheckoutBlockReason.invalidCart);
      }

      demand[sku] = entry.value;
    }

    if (demand.isEmpty) {
      throw const CheckoutBlocked(CheckoutBlockReason.invalidCart);
    }

    return demand;
  }

  Future<CheckoutPreflightResult> prepare() async {
    final fingerprint = checkoutDemandFingerprint(cart);
    final channel = readChannel();
    var demandChanged = false;

    void observeDemand() {
      if (checkoutDemandFingerprint(cart) != fingerprint) {
        demandChanged = true;
      }
    }

    cart.addListener(observeDemand);

    try {
      final result = await _prepareObserved(fingerprint, channel);

      if (demandChanged) {
        throw const CheckoutBlocked(CheckoutBlockReason.cartChanged);
      }

      _assertUnchanged(fingerprint, channel);
      return result;
    } finally {
      cart.removeListener(observeDemand);
    }
  }

  Future<CheckoutPreflightResult> _prepareObserved(
    String fingerprint,
    String channel,
  ) async {
    _assertUnchanged(fingerprint, channel);

    if (channel != 'ANTAR_KUY' && channel != 'PICKUP_OR_DIRECT') {
      throw const CheckoutBlocked(CheckoutBlockReason.channelChanged);
    }

    final token = await _readSession();

    _assertUnchanged(fingerprint, channel);

    if (token == null || token.trim().isEmpty) {
      throw const CheckoutBlocked(CheckoutBlockReason.invalidSession);
    }

    final refreshed = await catalog.refreshForCheckout();

    _assertUnchanged(fingerprint, channel);

    if (!refreshed) {
      throw const CheckoutBlocked(
        CheckoutBlockReason.catalogUnavailable,
      );
    }

    await _assertSession(token, fingerprint, channel);

    reconcileCartCatalog(cart, catalog);

    _assertUnchanged(fingerprint, channel);

    final demand = _validatedDemand();
    final catalogSnapshot = catalog.snapshot;
    final productIds = <String, String>{};

    for (final entry in cart.items.entries) {
      final sku = entry.key.sku;
      final id = entry.key.productId;

      if (sku == null ||
          id == null ||
          sku != entry.key.effectiveSku ||
          !demand.containsKey(sku)) {
        throw const CheckoutBlocked(CheckoutBlockReason.invalidCart);
      }

      final product = catalogSnapshot?.resolveProduct(
        id: id.toLowerCase(),
        sku: sku,
      );

      if (product == null || productIds.containsKey(sku)) {
        throw const CheckoutBlocked(CheckoutBlockReason.invalidCart);
      }

      productIds[sku] = product.id.toLowerCase();
    }

    if (productIds.length != demand.length ||
        productIds.values.toSet().length != demand.length) {
      throw const CheckoutBlocked(CheckoutBlockReason.invalidCart);
    }

    late final CatalogEligibilitySnapshot eligibility;

    try {
      eligibility = await loadEligibility(
        Map.unmodifiable(demand),
      );
    } catch (_) {
      throw const CheckoutBlocked(
        CheckoutBlockReason.eligibilityUnavailable,
      );
    }

    _assertUnchanged(fingerprint, channel);

    await _assertSession(token, fingerprint, channel);

    _validatedDemand();

    if (!identical(catalog.snapshot, catalogSnapshot)) {
      throw const CheckoutBlocked(
        CheckoutBlockReason.catalogUnavailable,
      );
    }

    final age = _clock().toUtc().difference(
          eligibility.snapshotAt.toUtc(),
        );

    if (age > const Duration(seconds: 60) ||
        age < const Duration(seconds: -5)) {
      throw const CheckoutBlocked(
        CheckoutBlockReason.eligibilityUnavailable,
      );
    }

    if (eligibility.pushcarts.isEmpty) {
      throw const CheckoutBlocked(
        CheckoutBlockReason.noEligiblePushcart,
      );
    }

    return CheckoutPreflightResult(
      token: token,
      channel: channel,
      fingerprint: fingerprint,
      demand: demand,
      productIds: productIds,
      eligibility: eligibility,
    );
  }
}
