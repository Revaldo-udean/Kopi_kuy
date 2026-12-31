import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../models/cart.dart';
import '../../models/cart_catalog.dart';
import '../../models/catalog_state.dart';
import '../../services/catalog_service.dart';
import '../../widgets/catalog_presentation.dart';
import '../../core/services/api_client.dart';
import '../../core/services/customer_auth_service.dart';
import '../../models/gerobak_state.dart';
import '../../services/order_service.dart';
import '../../services/checkout_preflight.dart';
import '../../models/menu_item.dart';
import '../../widgets/coffee_image.dart';
import '../../widgets/map_preview.dart';
import '../../widgets/sheets.dart';

/// Keranjang & Titik Antar: peta pin, alamat, daftar pesanan, ringkasan harga.
class CartScreen extends StatefulWidget {
  const CartScreen({
    super.key,
    this.catalogState,
    this.readCheckoutToken,
    this.loadCheckoutEligibility,
    this.checkoutApiFactory,
    this.checkoutClock,
  });

  final CatalogState? catalogState;
  final CheckoutTokenReader? readCheckoutToken;
  final CheckoutEligibilityLoader? loadCheckoutEligibility;
  final ApiClient Function()? checkoutApiFactory;
  final DateTime Function()? checkoutClock;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  static final ValueNotifier<bool> _submitting = ValueNotifier<bool>(false);

  final Map<String, int> _previousPrices = {};

  CatalogState get _catalog => widget.catalogState ?? sharedCatalogState;

  @override
  void initState() {
    super.initState();
    _catalog.addListener(_onCatalogChanged);
    Cart.instance.addListener(_onCartChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _onCatalogChanged();
      _catalog.refresh();
    });
  }

  void _onCatalogChanged() {
    if (!mounted) return;

    final changes = reconcileCartCatalog(Cart.instance, _catalog);

    setState(() {
      for (final entry in changes.entries) {
        _previousPrices.putIfAbsent(entry.key, () => entry.value);
      }
    });
  }

  void _onCartChanged() {
    final ids = Cart.instance.items.keys
        .map((item) => item.productId)
        .whereType<String>()
        .toSet();

    _previousPrices.removeWhere((id, _) => !ids.contains(id));
  }

  @override
  void dispose() {
    _catalog.removeListener(_onCatalogChanged);
    Cart.instance.removeListener(_onCartChanged);
    super.dispose();
  }

  bool _canCheckout() =>
      validateCartCatalog(Cart.instance, _catalog).canCheckout;

  String _readChannel() =>
      GerobakState.instance.antarKuy ? 'ANTAR_KUY' : 'PICKUP_OR_DIRECT';

  Future<String?> _readCheckoutToken() {
    final reader = widget.readCheckoutToken;

    return reader == null
        ? CustomerSessionStorage().readValidToken()
        : reader();
  }

  bool get _checkoutRouteActive =>
      mounted && ModalRoute.of(context)?.isCurrent == true;

  void _checkoutMessage(String message) {
    if (!_checkoutRouteActive) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _blockedMessage(CheckoutBlockReason reason) {
    switch (reason) {
      case CheckoutBlockReason.invalidSession:
      case CheckoutBlockReason.sessionChanged:
        return 'Sesi customer berubah atau tidak valid. Silakan login kembali.';
      case CheckoutBlockReason.cartChanged:
      case CheckoutBlockReason.channelChanged:
        return 'Pesanan berubah. Periksa kembali sebelum melanjutkan.';
      case CheckoutBlockReason.catalogUnavailable:
        return 'Katalog belum dapat diverifikasi. Silakan perbarui stok.';
      case CheckoutBlockReason.invalidCart:
        return 'Produk atau jumlah pesanan tidak tersedia.';
      case CheckoutBlockReason.eligibilityUnavailable:
        return 'Ketersediaan gerobak belum dapat diverifikasi.';
      case CheckoutBlockReason.noEligiblePushcart:
        return 'Belum ada gerobak yang dapat memenuhi seluruh pesanan.';
      case CheckoutBlockReason.cancelled:
        return 'Checkout dibatalkan sebelum pesanan dikirim.';
    }
  }

  Future<void> _submitCheckout() async {
    if (_submitting.value || !_checkoutRouteActive || !_canCheckout()) {
      return;
    }

    _submitting.value = true;

    final cart = Cart.instance;

    // Capture the prices visible when the customer confirms checkout.
    // Catalog reconciliation may replace MenuItem metadata during preflight.
    final confirmedPrices = <String, int>{
      for (final item in cart.items.keys)
        if (item.productId != null) item.productId!.toLowerCase(): item.price,
    };

    ApiClient? api;

    try {
      final prepared = await CheckoutPreflight(
        cart: cart,
        catalog: _catalog,
        readToken: _readCheckoutToken,
        loadEligibility: widget.loadCheckoutEligibility ??
            catalogService.fetchEligiblePushcarts,
        readChannel: _readChannel,
        isActive: () => _checkoutRouteActive,
        clock: widget.checkoutClock,
      ).prepare();

      if (!_checkoutRouteActive) return;

      final currentToken = await _readCheckoutToken();

      if (!_checkoutRouteActive) return;

      if (currentToken != prepared.token) {
        throw const CheckoutBlocked(
          CheckoutBlockReason.sessionChanged,
        );
      }

      if (_readChannel() != prepared.channel) {
        throw const CheckoutBlocked(
          CheckoutBlockReason.channelChanged,
        );
      }

      if (checkoutDemandFingerprint(cart) != prepared.fingerprint) {
        throw const CheckoutBlocked(
          CheckoutBlockReason.cartChanged,
        );
      }

      if (!_canCheckout()) {
        throw const CheckoutBlocked(
          CheckoutBlockReason.invalidCart,
        );
      }

      final now = (widget.checkoutClock ?? DateTime.now)().toUtc();
      final eligibilityAge =
          now.difference(prepared.eligibility.snapshotAt.toUtc());

      if (eligibilityAge > const Duration(seconds: 60) ||
          eligibilityAge < const Duration(seconds: -5)) {
        throw const CheckoutBlocked(
          CheckoutBlockReason.eligibilityUnavailable,
        );
      }

      // Demand identity deliberately excludes prices. A separate comparison
      // prevents silently submitting an order at newly refreshed prices.
      final currentPrices = <String, int>{
        for (final item in cart.items.keys)
          if (item.productId != null) item.productId!.toLowerCase(): item.price,
      };

      final pricesChanged = confirmedPrices.length != currentPrices.length ||
          confirmedPrices.entries.any(
            (entry) => currentPrices[entry.key] != entry.value,
          );

      if (pricesChanged) {
        _checkoutMessage(
          'Harga produk berubah. Periksa total terbaru sebelum melanjutkan.',
        );
        return;
      }

      // Capture all remaining payload fields synchronously.
      final pointName = cart.pointName;
      final pointAddress = cart.pointAddress;
      final note = cart.note;
      final couponCode = cart.coupon?.code;

      final idemKey = cart.checkoutKeyFor(
        channel: prepared.channel,
        customerSession: prepared.token,
      );

      final client = widget.checkoutApiFactory?.call() ?? ApiClient();
      api = client;

      final created = await OrderService(client).createPreparedOrder(
        prepared: prepared,
        pointName: pointName,
        pointAddress: pointAddress,
        note: note,
        couponCode: couponCode,
        idempotencyKey: idemKey,
      );

      if (!_checkoutRouteActive) return;

      final responseToken = await _readCheckoutToken();

      if (!_checkoutRouteActive) return;

      if (responseToken != prepared.token ||
          _readChannel() != prepared.channel ||
          checkoutDemandFingerprint(cart) != prepared.fingerprint) {
        return;
      }

      if (created == null || created.id.trim().isEmpty) {
        _checkoutMessage(
          'Hasil pesanan belum terkonfirmasi. Periksa riwayat atau coba kembali.',
        );
        return;
      }

      if (!mounted) return;

      // Preserve the existing completion and navigation contract.
      cart.completeCheckout(idemKey);

      if (prepared.channel == 'ANTAR_KUY') {
        GerobakState.instance.start();
        Navigator.pushNamed(context, AppRoutes.pilihGerobak);
      } else {
        Navigator.pushNamed(context, AppRoutes.payment);
      }
    } on CheckoutBlocked catch (error) {
      _checkoutMessage(_blockedMessage(error.reason));
    } catch (_) {
      // Do not expose raw API errors or session information.
      // An uncertain request retains its existing idempotency key.
      _checkoutMessage(
        'Pesanan belum terkonfirmasi. Periksa riwayat atau coba kembali.',
      );
    } finally {
      api?.close();
      _submitting.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: ListenableBuilder(
        listenable: Listenable.merge([
          Cart.instance,
          _catalog,
          _submitting,
        ]),
        builder: (context, _) {
          final cart = Cart.instance;
          final validation = validateCartCatalog(cart, _catalog);
          final checkoutEnabled = validation.canCheckout && !_submitting.value;
          return Column(
            children: [
              _header(context),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                  children: [
                    const MapPreview(height: 200),
                    Transform.translate(
                      offset: const Offset(0, -38),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: _addressCard(context, cart),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Pesananmu',
                                  style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.coffeeDark)),
                              Text('Gerobak belum ditentukan',
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textBrown)),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (cart.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text('Keranjang masih kosong.',
                                  style:
                                      TextStyle(color: AppColors.coffeeDark)),
                            ),
                          if (!validation.catalogFresh)
                            CatalogStatusPanel(state: _catalog)
                          else ...[
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _submitting.value
                                    ? null
                                    : () async {
                                        await _catalog.refresh();
                                      },
                                child: const Text('Perbarui stok'),
                              ),
                            ),
                          ],
                          for (final line in validation.lines) _itemRow(line),
                          if (!cart.isEmpty && !validation.canCheckout)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 12),
                              child: Text(
                                'Periksa kembali produk dan stok sebelum melanjutkan.',
                                style: TextStyle(
                                  color: Color(0xFFB3261E),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          const SizedBox(height: 4),
                          _summary(cart.total),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    12, 0, 12, MediaQuery.of(context).padding.bottom + 14),
                child: GestureDetector(
                  onTap: checkoutEnabled ? _submitCheckout : null,
                  child: Container(
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(
                        colors: checkoutEnabled
                            ? const [Color(0xFFDB8E3C), Color(0xFFB8651B)]
                            : const [Color(0xFFB8ADA1), Color(0xFF94897E)],
                      ),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x40B8651B),
                            blurRadius: 14,
                            offset: Offset(0, 6))
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _submitting.value
                              ? 'Memproses...'
                              : checkoutEnabled
                                  ? 'Lanjut Bayar'
                                  : 'Pesanan belum siap',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.chevron_right, color: AppColors.white),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.headerBg,
      padding: EdgeInsets.fromLTRB(
          14, MediaQuery.of(context).padding.top + 10, 14, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 44,
              height: 44,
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
              child:
                  const Icon(Icons.chevron_left, color: AppColors.coffeeDark),
            ),
          ),
          const SizedBox(width: 14),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Keranjang & Titik Antar',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.coffeeDark)),
              Text('Verifikasi ketersediaan saat checkout',
                  style: TextStyle(fontSize: 13, color: AppColors.textBrown)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _addressCard(BuildContext context, Cart cart) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
              color: Color(0x26000000), blurRadius: 14, offset: Offset(0, 5))
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined, color: AppColors.amber),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cart.pointName,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.coffeeDark)),
                    Text(cart.pointAddress,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.amberDark)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _submitting.value
                    ? null
                    : () => showDeliveryPointSheet(context),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Text('Ubah',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.amber)),
                ),
              ),
            ],
          ),
          if (cart.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                  color: const Color(0xFFFCF3E4),
                  borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.description_outlined,
                      size: 16, color: AppColors.textBrown),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('Catatan: ${cart.note}',
                        style: const TextStyle(
                            fontSize: 14, color: AppColors.textBrown)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _itemRow(CartCatalogLine line) {
    final m = line.item;
    final qty = line.quantity;
    final product = line.product;
    final oldPrice = _previousPrices[m.productId];

    final stockLabel = product == null
        ? 'Stok belum terverifikasi'
        : 'Sisa ${product.availableQuantity}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          SizedBox(
              width: 56,
              height: 56,
              child: CoffeeImage(
                  image: m.image, colors: m.colors, radius: 16, iconSize: 26)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.name,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coffeeDark)),
                Text('${rupiah(m.price)} · $stockLabel',
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textBrown)),
                if (oldPrice != null && oldPrice != m.price)
                  Text(
                    'Harga berubah: ${rupiah(oldPrice)} → ${rupiah(m.price)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.coffeeDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (line.message != null)
                  Text(
                    line.message!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB3261E),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          _qtyButton(
            Icons.remove,
            _submitting.value ? null : () => Cart.instance.remove(m),
            dark: false,
          ),
          SizedBox(
            width: 34,
            child: Text('$qty',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.coffeeDark)),
          ),
          _qtyButton(
            Icons.add,
            line.canIncrease && !_submitting.value
                ? () {
                    if (_submitting.value) return;
                    addCurrentCatalogProduct(_catalog, m);
                  }
                : null,
            dark: true,
          ),
        ],
      ),
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback? onTap, {required bool dark}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: onTap == null
              ? const Color(0xFFD6CFC5)
              : dark
                  ? AppColors.coffeeDark
                  : const Color(0xFFF3E4CC),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon,
            size: 18, color: dark ? AppColors.white : AppColors.coffeeDark),
      ),
    );
  }

  Widget _summary(int subtotal) {
    Widget line(String l, Widget r) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l,
                  style: const TextStyle(
                      fontSize: 15, color: AppColors.textBrown)),
              r,
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1F000000), blurRadius: 14, offset: Offset(0, 5))
        ],
      ),
      child: Column(
        children: [
          line(
              'Subtotal',
              Text(rupiah(subtotal),
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.coffeeDark))),
          line(
              'Ongkos antar',
              const Text('Rp0 · Gratis',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.green))),
          const Divider(color: Color(0xFFF0E2C8)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Total',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.coffeeDark)),
              Text(rupiah(subtotal),
                  style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.coffeeDark)),
            ],
          ),
        ],
      ),
    );
  }
}
