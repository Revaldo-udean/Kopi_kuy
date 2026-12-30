import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/services/api_client.dart';
import '../../core/services/customer_auth_service.dart';
import '../../services/order_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/cart.dart';
import '../../models/menu_item.dart';
import '../../models/nav_state.dart';
import '../../models/user.dart';
import '../../widgets/sheets.dart';
import '../../widgets/pill_chip.dart';

class _Order {
  const _Order(this.code, this.date, this.items, this.total, this.status,
      {this.kuyBareng = false, this.route});
  final String code, date, items, total, status;
  final bool kuyBareng;
  final String? route; // halaman detail yang dibuka saat kartu diketuk
}

const _orders = [
  _Order('KK-0291', '27 Okt 2026, 09.20 · QRIS',
      '2x Aren Latte, 1x Ice Chocolate', 'Rp52.000', 'Selesai'),
  _Order('KK-0277', '25 Okt 2026, 13.05 · QRIS', 'Bagianmu: 1x Kopi Susu',
      'Rp15.000', 'Selesai',
      kuyBareng: true),
  _Order('KK-0260', '22 Okt 2026, 08.40 · QRIS', '1x Americano',
      'Rp12.000', 'Dibatalkan'),
  _Order(
      'KK-0255',
      '19 Okt 2026, 10.15 · QRIS',
      '2x Aren Latte, 1x Ice Chocolate',
      'Rp52.000',
      'Refund diproses',
      route: AppRoutes.orderDetail),
  _Order(
      'KK-0249',
      '17 Okt 2026, 15.30 · QRIS',
      '2x Aren Latte, 1x Ice Chocolate',
      'Rp52.000',
      'Refund berhasil',
      route: AppRoutes.orderDetailDone),
  _Order('KK-0243', '15 Okt 2026, 12.00 · QRIS',
      'Bagianmu: 1x Aren Latte', 'Rp18.000', 'Refund diproses',
      kuyBareng: true, route: AppRoutes.groupRefund),
  _Order('KK-0238', '12 Okt 2026, 16.45 · QRIS',
      'Bagianmu: 1x Aren Latte', 'Rp18.000', 'Refund berhasil',
      kuyBareng: true, route: AppRoutes.groupRefundDone),
];

/// Riwayat Belanja: kartu poin + filter + daftar pesanan.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filter = 'Semua';
  bool _hasCustomerSession = false;
  List<_Order> _remoteOrders = const [];

  @override
  void initState() {
    super.initState();
    _loadRemoteOrders();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadRemoteOrders();
  }

  Future<void> _loadRemoteOrders() async {
    final token = await CustomerSessionStorage().readValidToken();
    if (!mounted) return;
    if (token == null || token.isEmpty) {
      setState(() {
        _hasCustomerSession = false;
        _remoteOrders = const [];
      });
      return;
    }

    setState(() {
      _hasCustomerSession = true;
    });

    final api = ApiClient();
    try {
      final svc = OrderService(api);
      try { await svc.syncMenuCatalog(); } catch (_) {}
      final orders = await svc.fetchMyOrders();
      if (!mounted) return;
      final mapped = orders
          .map((o) => _Order(
                o.orderNumber,
                o.status,
                o.itemsSummary.isNotEmpty ? o.itemsSummary : o.pointName,
                rupiah(o.totalAmount),
                o.status,
                kuyBareng: o.channel.toUpperCase().contains('BARENG'),
              ))
          .toList(growable: false);
      setState(() => _remoteOrders = mapped);
    } catch (_) {
      if (mounted) setState(() => _remoteOrders = const []);
    } finally {
      api.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sourceOrders = _hasCustomerSession ? _remoteOrders : _orders;
    final list = sourceOrders.where((o) {
      if (_filter == 'Kuy Bareng!') return o.kuyBareng;
      if (_filter == 'Antar Kuy') return !o.kuyBareng;
      return true;
    }).toList();
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.headerBg,
            padding: EdgeInsets.fromLTRB(
                20, MediaQuery.of(context).padding.top + 14, 20, 14),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => mainTab.value = 0,
                  child: const Icon(Icons.arrow_back, color: AppColors.coffeeDark),
                ),
                const SizedBox(width: 18),
                const Text('Riwayat Belanja',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coffeeDark)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 20),
              children: [
                _pointsCard(),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      for (final f in [
                        'Semua',
                        'Antar Kuy',
                        'Kuy Bareng!'
                      ]) ...[
                        _chip(f),
                        const SizedBox(width: 10),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (final o in list) _orderCard(o),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label) {
    final sel = _filter == label;
    return GestureDetector(
      onTap: () => setState(() => _filter = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: sel ? AppColors.coffeeDark : AppColors.white,
          borderRadius: BorderRadius.circular(22),
          border: sel ? null : Border.all(color: const Color(0xFFFFE9A0)),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: sel ? AppColors.white : AppColors.coffeeDark)),
      ),
    );
  }

  Widget _pointsCard() {
    return ListenableBuilder(
      listenable: UserProfile.instance,
      builder: (context, _) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 0),
      padding: const EdgeInsets.fromLTRB(24, 20, 20, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const RadialGradient(
          center: Alignment(0.6, -0.8),
          radius: 1.3,
          colors: [Color(0xFF5E3A22), Color(0xFF331F14), Color(0xFF2B1810)],
          stops: [0, 0.5, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Poin Setia',
                  style: TextStyle(color: Color(0xFFEBDCC8), fontSize: 14)),
              GestureDetector(
                onTap: () => showRewardsSheet(context),
                child: const Icon(Icons.card_giftcard, color: AppColors.amber),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(UserProfile.instance.pointsText,
                  style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.w800)),
              SizedBox(width: 8),
              Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('poin',
                    style: TextStyle(
                        color: Color(0xFFF2B552),
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const Text('+52 poin dari pesanan KK-0291 · hari ini',
              style: TextStyle(color: Color(0xFFEBDCC8), fontSize: 13)),
          const SizedBox(height: 14),
          Row(
            children: [
              GestureDetector(
                onTap: () => showPointsHistorySheet(context),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                      color: const Color(0xFF4A3A33),
                      borderRadius: BorderRadius.circular(22)),
                  child: const Text('Riwayat poin',
                      style: TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => showRewardsSheet(context),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                      color: AppColors.amber,
                      borderRadius: BorderRadius.circular(22)),
                  child: const Text('Tukar hadiah',
                      style: TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14)),
                ),
              ),
            ],
          ),
        ],
      ),
    ));
  }

  /// "Pesan Lagi": isi keranjang dengan menu pesanan lama lalu buka Keranjang.
  void _reorder(_Order o) {
    const map = <String, List<(int, int)>>{
      'KK-0291': [(0, 2), (3, 1)],
      'KK-0277': [(1, 1)],
      'KK-0260': [(2, 1)],
      'KK-0255': [(0, 2), (3, 1)],
      'KK-0249': [(0, 2), (3, 1)],
      'KK-0243': [(0, 1)],
      'KK-0238': [(0, 1)],
    };
    final list = (map[o.code] ?? [(0, 1)])
        .map((e) => (menuItems[e.$1], e.$2))
        .where((e) => !e.$1.soldOut)
        .toList();
    Cart.instance.fill(list);
    snack(context, 'Menu ${o.code} masuk keranjang');
    Navigator.pushNamed(context, AppRoutes.cart);
  }

  Widget _orderCard(_Order o) {
    final cancelled = o.status == 'Dibatalkan';
    final pending = o.status == 'Refund diproses';
    return GestureDetector(
      onTap:
          o.route == null ? null : () => Navigator.pushNamed(context, o.route!),
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1F000000), blurRadius: 12, offset: Offset(0, 4))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(o.code,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coffeeDark)),
                if (o.kuyBareng) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                        color: AppColors.coffeeDark,
                        borderRadius: BorderRadius.circular(10)),
                    child: const Text('Kuy Bareng!',
                        style: TextStyle(
                            color: Color(0xFFF2B552),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800)),
                  ),
                ],
                const Spacer(),
                cancelled
                    ? PillChip.red(o.status)
                    : pending
                        ? PillChip(o.status,
                            color: AppColors.amberDark,
                            background: const Color(0xFFFCEBC9))
                        : PillChip.green(o.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(o.date,
                style:
                    const TextStyle(fontSize: 13, color: AppColors.textBrown)),
            const SizedBox(height: 8),
            Text(o.items,
                style:
                    const TextStyle(fontSize: 15, color: AppColors.coffeeDark)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(o.total,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coffeeDark)),
                GestureDetector(
                  onTap: () => _reorder(o),
                  child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFCF0DC),
                      borderRadius: BorderRadius.circular(14)),
                  child: const Row(
                    children: [
                      Icon(Icons.refresh, size: 17, color: AppColors.amberDark),
                      SizedBox(width: 6),
                      Text('Pesan Lagi',
                          style: TextStyle(
                              color: AppColors.amberDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5)),
                    ],
                  ),
                )),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
