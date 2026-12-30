import '../core/services/api_client.dart';
import '../core/services/customer_auth_service.dart';

class KuyBarengItem {
  const KuyBarengItem({
    required this.sku,
    required this.name,
    required this.qty,
    required this.unitPrice,
    required this.lineTotal,
  });

  final String sku;
  final String name;
  final int qty;
  final int unitPrice;
  final int lineTotal;

  factory KuyBarengItem.fromJson(Map<String, dynamic> json) {
    final qty = (json['qty'] as num?)?.toInt() ?? 1;
    final unitPrice = (json['unitPrice'] as num?)?.toInt() ?? 0;
    final lineTotal = (json['lineTotal'] as num?)?.toInt() ?? (qty * unitPrice);
    return KuyBarengItem(
      sku: (json['sku'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Menu',
      qty: qty,
      unitPrice: unitPrice,
      lineTotal: lineTotal,
    );
  }
}

class KuyBarengMember {
  const KuyBarengMember({
    required this.id,
    required this.customerId,
    required this.displayName,
    required this.isHost,
    required this.items,
    required this.subtotal,
    required this.paid,
  });

  final String id;
  final String customerId;
  final String displayName;
  final bool isHost;
  final List<KuyBarengItem> items;
  final int subtotal;
  final bool paid;

  String get itemsSummary {
    if (items.isEmpty) return 'Belum pilih menu';
    return items.map((e) => '${e.qty}x ${e.name}').join(', ');
  }

  factory KuyBarengMember.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems.whereType<Map<String, dynamic>>().map(KuyBarengItem.fromJson).toList(growable: false)
        : const <KuyBarengItem>[];
    return KuyBarengMember(
      id: (json['id'] as String?) ?? '',
      customerId: (json['customerId'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? 'Peserta',
      isHost: (json['isHost'] as bool?) ?? false,
      items: items,
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      paid: (json['paid'] as bool?) ?? false,
    );
  }
}

class KuyBarengRoomData {
  const KuyBarengRoomData({
    required this.id,
    required this.roomCode,
    required this.pointName,
    required this.gerobakNo,
    required this.status,
    required this.totalAmount,
    required this.paidCount,
    required this.members,
  });

  final String id;
  final String roomCode;
  final String pointName;
  final String? gerobakNo;
  final String status;
  final int totalAmount;
  final int paidCount;
  final List<KuyBarengMember> members;

  factory KuyBarengRoomData.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'];
    final members = rawMembers is List
        ? rawMembers.whereType<Map<String, dynamic>>().map(KuyBarengMember.fromJson).toList(growable: false)
        : const <KuyBarengMember>[];
    return KuyBarengRoomData(
      id: (json['id'] as String?) ?? '',
      roomCode: (json['roomCode'] as String?) ?? 'KUY7Q2',
      pointName: (json['pointName'] as String?) ?? 'Lobi Kampus',
      gerobakNo: json['gerobakNo'] as String?,
      status: (json['status'] as String?) ?? 'OPEN',
      totalAmount: (json['totalAmount'] as num?)?.toInt() ?? 0,
      paidCount: (json['paidCount'] as num?)?.toInt() ?? 0,
      members: members,
    );
  }
}

class KuyBarengService {
  KuyBarengService(this._api, {CustomerSessionStorage? sessionStorage})
      : _sessionStorage = sessionStorage ?? CustomerSessionStorage();

  static String? activeRoomCode;

  final ApiClient _api;
  final CustomerSessionStorage _sessionStorage;

  Future<KuyBarengRoomData?> createRoom({
    String? pointName,
    String? gerobakNo,
  }) async {
    final token = await _sessionStorage.readValidToken();
    if (token == null) return null;

    final res = await _api.post(
      '/kuy-bareng/rooms',
      token: token,
      body: {
        if (pointName != null && pointName.trim().isNotEmpty) 'pointName': pointName.trim(),
        if (gerobakNo != null && gerobakNo.trim().isNotEmpty) 'gerobakNo': gerobakNo.trim(),
      },
    );

    final rawRoom = res['room'];
    if (rawRoom is Map<String, dynamic>) {
      return KuyBarengRoomData.fromJson(rawRoom);
    }
    return null;
  }

  Future<KuyBarengRoomData?> joinRoom(String code, {String? displayName}) async {
    final token = await _sessionStorage.readValidToken();
    if (token == null) return null;

    final res = await _api.post(
      '/kuy-bareng/rooms/join',
      token: token,
      body: {
        'code': code.trim().toUpperCase(),
        if (displayName != null && displayName.trim().isNotEmpty) 'displayName': displayName.trim(),
      },
    );

    final rawRoom = res['room'];
    if (rawRoom is Map<String, dynamic>) {
      return KuyBarengRoomData.fromJson(rawRoom);
    }
    return null;
  }

  Future<KuyBarengRoomData?> getRoom(String code) async {
    final token = await _sessionStorage.readValidToken();
    if (token == null) return null;

    final clean = code.trim().toUpperCase();
    final res = await _api.get('/kuy-bareng/rooms/$clean', token: token);
    final rawRoom = res['room'];
    if (rawRoom is Map<String, dynamic>) {
      return KuyBarengRoomData.fromJson(rawRoom);
    }
    return null;
  }

  Future<KuyBarengRoomData?> addItem({
    required String code,
    required String sku,
    required int qty,
  }) async {
    final token = await _sessionStorage.readValidToken();
    if (token == null) return null;

    final clean = code.trim().toUpperCase();
    final res = await _api.post(
      '/kuy-bareng/rooms/$clean/items',
      token: token,
      body: {
        'sku': sku.trim().toUpperCase(),
        'qty': qty,
      },
    );

    final rawRoom = res['room'];
    if (rawRoom is Map<String, dynamic>) {
      return KuyBarengRoomData.fromJson(rawRoom);
    }
    return null;
  }
}
