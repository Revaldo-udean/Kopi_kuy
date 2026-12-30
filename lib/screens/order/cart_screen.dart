import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../models/cart.dart';
import '../../core/services/api_client.dart';
import '../../core/services/customer_auth_service.dart';
import '../../models/gerobak_state.dart';
import '../../services/order_service.dart';
import '../../models/menu_item.dart';
import '../../widgets/coffee_image.dart';
import '../../widgets/map_preview.dart';
import '../../widgets/sheets.dart';

/// Keranjang & Titik Antar: peta pin, alamat, daftar pesanan, ringkasan harga.
class CartScreen extends StatelessWidget {
  static final ValueNotifier<bool> _submitting = ValueNotifier<bool>(false);
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: ListenableBuilder(
        listenable: Cart.instance,
        builder: (context, _) {
          final cart = Cart.instance;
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
                              Text('Bang Dayat · 350 m',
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
                          for (final e in cart.items.entries)
                            _itemRow(e.key, e.value),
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
                  onTap: (cart.isEmpty || _submitting.value)
                      ? null
                      : () async {
                          if (_submitting.value) return;
                          _submitting.value = true;
                          final g = GerobakState.instance;
                          final channel =
                              g.antarKuy ? 'ANTAR_KUY' : 'PICKUP_OR_DIRECT';

                          String? token;
                          try {
                            token =
                                await CustomerSessionStorage().readValidToken();
                          } catch (e) {
                            _submitting.value = false;
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                    Text('Gagal membaca sesi customer: $e'),
                              ),
                            );
                            return;
                          }
                          if (token == null || token.isEmpty) {
                            _submitting.value = false;
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Silakan login akun customer terlebih dahulu sebelum membuat pesanan.'),
                              ),
                            );
                            return;
                          }

                          final idemKey = cart.checkoutKeyFor(
                            channel: channel,
                            customerSession: token,
                          );

                          final api = ApiClient();
                          try {
                            final created =
                                await OrderService(api).createOrderFromCart(
                              cart: cart,
                              channel: channel,
                              idempotencyKey: idemKey,
                            );
                            if (!context.mounted) return;
                            if (created == null || created.id.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Gagal membuat pesanan. Silakan coba lagi.')),
                              );
                              return;
                            }
                            cart.completeCheckout(idemKey);
                            if (g.antarKuy) {
                              g.start();
                              Navigator.pushNamed(
                                  context, AppRoutes.pilihGerobak);
                            } else {
                              Navigator.pushNamed(context, AppRoutes.payment);
                            }
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text('Gagal membuat pesanan: $e')),
                            );
                          } finally {
                            api.close();
                            _submitting.value = false;
                          }
                        },
                  child: Container(
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                          colors: [Color(0xFFDB8E3C), Color(0xFFB8651B)]),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x40B8651B),
                            blurRadius: 14,
                            offset: Offset(0, 6))
                      ],
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Lanjut Bayar',
                            style: TextStyle(
                                color: AppColors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800)),
                        SizedBox(width: 8),
                        Icon(Icons.chevron_right, color: AppColors.white),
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
              Text('Riders 503',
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
                onTap: () => showDeliveryPointSheet(context),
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

  Widget _itemRow(MenuItem m, int qty) {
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
                Text('${rupiah(m.price)} · Sisa ${m.stock}',
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textBrown)),
              ],
            ),
          ),
          _qtyButton(Icons.remove, () => Cart.instance.remove(m), dark: false),
          SizedBox(
            width: 34,
            child: Text('$qty',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.coffeeDark)),
          ),
          _qtyButton(Icons.add, () => Cart.instance.add(m), dark: true),
        ],
      ),
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback onTap, {required bool dark}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: dark ? AppColors.coffeeDark : const Color(0xFFF3E4CC),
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
