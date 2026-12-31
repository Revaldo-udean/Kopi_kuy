import '../core/services/api_client.dart';
import '../core/services/customer_auth_service.dart';
import '../models/cart.dart';
import '../models/menu_item.dart';
import 'checkout_preflight.dart';

class CustomerOrderItemRecord {
  const CustomerOrderItemRecord._({
    required this.productId,
    required this.sku,
    required this.qty,
  });

  final String productId;
  final String sku;
  final int qty;

  static List<CustomerOrderItemRecord> parseItems(Object? raw) {
    if (raw is! List || raw.isEmpty) {
      return const [];
    }

    final result = <CustomerOrderItemRecord>[];
    final ids = <String>{};
    final skus = <String>{};
    final uuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );

    for (final entry in raw) {
      if (entry is! Map<String, dynamic>) {
        return const [];
      }

      final id = entry['productId'];
      final sku = entry['sku'];
      final qty = entry['qty'];

      if (id is! String ||
          !uuid.hasMatch(id) ||
          sku is! String ||
          sku.isEmpty ||
          sku != sku.trim() ||
          sku.length > 64 ||
          qty is! int ||
          qty <= 0 ||
          qty > 9007199254740991) {
        return const [];
      }

      final normalizedId = id.toLowerCase();

      if (!ids.add(normalizedId) || !skus.add(sku)) {
        return const [];
      }

      result.add(CustomerOrderItemRecord._(
        productId: normalizedId,
        sku: sku,
        qty: qty,
      ));
    }

    return List<CustomerOrderItemRecord>.unmodifiable(result);
  }
}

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
    this.items = const [],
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
  final List<CustomerOrderItemRecord> items;

  bool get hasStructuredItems => items.isNotEmpty;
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
          final qty = raw['qty'];
          final name = raw['name'];
          if (qty is int && qty > 0 && name is String && name.isNotEmpty) {
            parts.add('${qty}x $name');
          }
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
      items: CustomerOrderItemRecord.parseItems(rawItems),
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
      final mapped =
          rawItems.whereType<Map<String, dynamic>>().toList(growable: false);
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

  /// Submit the immutable demand approved by checkout preflight.
  /// Never reread mutable cart state or substitute another session.
  Future<CustomerOrderRecord?> createPreparedOrder({
    required CheckoutPreflightResult prepared,
    required String pointName,
    required String pointAddress,
    required String note,
    required String? couponCode,
    required String idempotencyKey,
  }) async {
    if (prepared.token.trim().isEmpty ||
        prepared.demand.isEmpty ||
        prepared.productIds.length != prepared.demand.length ||
        prepared.eligibility.pushcarts.isEmpty ||
        idempotencyKey.trim().isEmpty ||
        (prepared.channel != 'ANTAR_KUY' &&
            prepared.channel != 'PICKUP_OR_DIRECT')) {
      throw ArgumentError('Invalid prepared checkout');
    }

    final itemsPayload = <Map<String, dynamic>>[];

    final seenIds = <String>{};
    final uuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );

    for (final entry in prepared.demand.entries) {
      final productId = prepared.productIds[entry.key];

      if (productId == null ||
          !uuid.hasMatch(productId) ||
          !seenIds.add(productId.toLowerCase()) ||
          entry.key.trim().isEmpty ||
          entry.key != entry.key.trim() ||
          entry.key.length > 64 ||
          entry.value <= 0 ||
          entry.value > 9007199254740991) {
        throw ArgumentError('Invalid prepared order item');
      }

      itemsPayload.add({
        'productId': productId.toLowerCase(),
        'sku': entry.key,
        'qty': entry.value,
      });
    }

    final response = await _api.post(
      '/orders',
      token: prepared.token,
      extraHeaders: {
        'X-Idempotency-Key': idempotencyKey,
      },
      body: {
        'channel': prepared.channel,
        'pointName': pointName,
        'pointAddress': pointAddress,
        'note': note,
        if (couponCode != null) 'couponCode': couponCode,
        'items': itemsPayload,
      },
    );

    final rawOrder = response['order'];

    if (rawOrder is! Map<String, dynamic>) return null;

    final rawId = rawOrder['id'];

    if (rawId is! String || rawId.trim().isEmpty) return null;

    return CustomerOrderRecord.fromJson(rawOrder);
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
