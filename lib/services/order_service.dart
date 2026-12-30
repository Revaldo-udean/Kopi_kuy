import '../core/services/api_client.dart';
import '../core/services/customer_auth_service.dart';
import '../models/cart.dart';
import '../models/menu_item.dart';

class CustomerOrderRecord {
  const CustomerOrderRecord({
    required this.id,
    required this.orderNumber,
    required this.channel,
    required this.status,
    required this.pointName,
    required this.pointAddress,
    required this.subtotal,
    required this.discount,
    required this.totalAmount,
    required this.itemsSummary,
    required this.createdAtLabel,
    this.note,
  });

  final String id;
  final String orderNumber;
  final String channel;
  final String status;
  final String pointName;
  final String pointAddress;
  final int subtotal;
  final int discount;
  final int totalAmount;
  final String itemsSummary;
  final String createdAtLabel;
  final String? note;

  bool get isAntarKuy => channel.toUpperCase() == 'ANTAR_KUY';

  String get statusLabel {
    switch (status.toUpperCase()) {
      case 'CREATED':
        return 'Pesanan dibuat';
      case 'CONFIRMED':
        return 'Dikonfirmasi';
      case 'PREPARING':
        return 'Disiapkan';
      case 'ON_DELIVERY':
        return 'Sedang diantar';
      case 'COMPLETED':
        return 'Selesai';
      case 'CANCELLED':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  factory CustomerOrderRecord.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final parts = <String>[];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is Map<String, dynamic>) {
          final qty = (raw['qty'] as num?)?.toInt() ?? 1;
          final name = (raw['name'] as String?) ?? 'Menu';
          parts.add('${qty}x $name');
        }
      }
    }

    final createdRaw = (json['createdAt'] as String?) ?? '';
    final parsedDate = DateTime.tryParse(createdRaw)?.toLocal();
    final dateLabel = parsedDate != null
        ? '${parsedDate.day.toString().padLeft(2, '0')}/${parsedDate.month.toString().padLeft(2, '0')}/${parsedDate.year} '
            '${parsedDate.hour.toString().padLeft(2, '0')}:${parsedDate.minute.toString().padLeft(2, '0')}'
        : 'Baru saja';

    return CustomerOrderRecord(
      id: (json['id'] as String?) ?? '',
      orderNumber: (json['orderNumber'] as String?) ?? 'KK-ORDER',
      channel: (json['channel'] as String?) ?? 'ANTAR_KUY',
      status: (json['status'] as String?) ?? 'CREATED',
      pointName: (json['pointName'] as String?) ?? '',
      pointAddress: (json['pointAddress'] as String?) ?? '',
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      discount: (json['discount'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toInt() ?? 0,
      itemsSummary: parts.isEmpty ? 'Pesanan Kopi Kuy' : parts.join(', '),
      createdAtLabel: dateLabel,
      note: json['note'] as String?,
    );
  }
}

class OrderService {
  OrderService(this._api, {CustomerSessionStorage? sessionStorage})
      : _sessionStorage = sessionStorage ?? CustomerSessionStorage();

  final ApiClient _api;
  final CustomerSessionStorage _sessionStorage;

  Future<void> syncMenuCatalog() async {
    final res = await _api.get('/menu');
    final rawItems = res['items'];
    if (rawItems is List) {
      final mapped = rawItems
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
      applyBackendMenuCatalog(mapped);
    }
  }

  Future<CustomerOrderRecord?> createOrderFromCart({
    required Cart cart,
    required String channel,
    String? idempotencyKey,
  }) async {
    final token = await _sessionStorage.readValidToken();
    if (token == null || cart.isEmpty) return null;

    final itemsPayload = <Map<String, dynamic>>[];
    for (final entry in cart.items.entries) {
      itemsPayload.add({
        'sku': entry.key.effectiveSku,
        'qty': entry.value,
      });
    }

    final trimmedKey = idempotencyKey?.trim();
    final res = await _api.post(
      '/orders',
      token: token,
      extraHeaders: {
        if (trimmedKey != null && trimmedKey.isNotEmpty)
          'X-Idempotency-Key': trimmedKey,
      },
      body: {
        'channel': channel,
        'pointName': cart.pointName,
        'pointAddress': cart.pointAddress,
        'note': cart.note,
        if (cart.coupon != null) 'couponCode': cart.coupon!.code,
        'items': itemsPayload,
      },
    );

    final rawOrder = res['order'];
    if (rawOrder is Map<String, dynamic>) {
      return CustomerOrderRecord.fromJson(rawOrder);
    }
    return null;
  }

  Future<List<CustomerOrderRecord>> fetchMyOrders() async {
    final token = await _sessionStorage.readValidToken();
    if (token == null) return const <CustomerOrderRecord>[];

    final res = await _api.get('/orders/my', token: token);
    final rawOrders = res['orders'];
    if (rawOrders is! List) return const <CustomerOrderRecord>[];

    return rawOrders
        .whereType<Map<String, dynamic>>()
        .map(CustomerOrderRecord.fromJson)
        .toList(growable: false);
  }
}
