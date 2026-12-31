import 'dart:typed_data';

import 'package:flutter/foundation.dart';

/// Menu yang dijual di gerobak rider.
class RiderMenu {
  const RiderMenu(this.name, this.price);
  final String name;
  final int price;
}

const riderMenu = <RiderMenu>[
  RiderMenu('Kopi Susu', 8000),
  RiderMenu('Americano', 8000),
  RiderMenu('Aren Latte', 10000),
  RiderMenu('Matcha Latte', 12000),
];

/// Satu pesanan online (Antar Kuy!).
class OnlineOrder {
  OnlineOrder({
    required this.id,
    required this.customer,
    required this.items,
    required this.point,
    required this.address,
    required this.total,
    this.status = 'baru',
    this.reason = '',
  });
  final String id;
  final String customer;
  final String items; // contoh: "1X Kopi Susu, 2X Americano"
  final String point;
  final String address;
  final int total;
  String status; // baru, berjalan, selesai, ditolak
  String reason;
}

class SalesDay {
  const SalesDay(this.label, this.cups, this.max, this.qris, this.cash);
  final String label;
  final int cups, max, qris, cash;
}

/// Data petugas/rider (Bang Dayat, gerobak 503). Satu objek dipakai semua layar rider.
class RiderState extends ChangeNotifier {
  RiderState._();
  static final RiderState instance = RiderState._();

  Uint8List? photo; // foto profil
  String name = 'Dayat';
  String phone = '+62 812 3456 7890';
  String cart = '503';
  bool cartFromBackend = false;
  bool active = true; // Aktif / Istirahat
  bool notifOn = true;
  final int received = 15;

  /// Cup terjual hari ini per menu (jumlahnya sama dengan [cupsToday]).
  final Map<String, int> soldMenu = {
    'Kopi Susu': 14,
    'Americano': 10,
    'Aren Latte': 30,
    'Matcha Latte': 24,
  };

  int cupsToday = 78;
  int qrisToday = 640000;
  int cashToday = 140000;
  int cashDeposited = 200000;
  bool cardSent = false;
  bool morningDone = false;
  bool eveningDone = false;
  int points = 1250;

  final Map<String, int> stock = {
    'Kopi Susu': 6,
    'Americano': 3,
    'Aren Latte': 4,
    'Matcha Latte': 3,
  };
  final Map<String, int> broken = {
    'Kopi Susu': 0,
    'Americano': 0,
    'Aren Latte': 0,
    'Matcha Latte': 0,
  };

  final List<OnlineOrder> orders = [
    OnlineOrder(
        id: '503',
        customer: 'Raehan',
        items: '1X Kopi Susu, 2X Citrus Americano, 1X Aren Latte',
        point: 'Lobi Gedung B',
        address: 'Telkom University Jakarta, Jl. Halimun Raya',
        total: 34000),
  ];
  final List<OnlineOrder> doneOrders = [
    OnlineOrder(
        id: '503',
        customer: 'Defari',
        items: '1X Kopi Susu',
        point: 'Gedung A',
        address: 'Telkom University Jakarta',
        total: 8000,
        status: 'selesai'),
  ];

  final List<SalesDay> days = const [
    SalesDay('Kemarin', 90, 90, 720000, 180000),
    SalesDay('30/09/2026', 100, 100, 820000, 180000),
    SalesDay('29/09/2026', 80, 90, 690000, 120000),
    SalesDay('28/09/2026', 90, 90, 820000, 180000),
    SalesDay('27/09/2026', 90, 100, 820000, 180000),
    SalesDay('26/09/2026', 90, 90, 820000, 180000),
  ];

  final List<String> notifications = [
    'Peringatan dari checker: Stok "Citrus Americano" menipis (sisa 2)!',
    'Stok "Es Batu" habis, Rider kuy datang ke Hub.',
    'Permintaan "2 Kopi Susu" diganti menjadi "2 Americano" karena stok kosong.',
  ];

  int get income => qrisToday + cashToday;
  int get totalDay => cupsToday;
  int sisa(String n) => stock[n] ?? 0;
  int sold(String n) => received - (stock[n] ?? 0) - (broken[n] ?? 0);

  OnlineOrder? get incoming {
    for (final o in orders) {
      if (o.status == 'baru' || o.status == 'berjalan') return o;
    }
    return null;
  }

  void resetAccountState() {
    photo = null;
    name = '';
    phone = '';
    cart = '';
    cartFromBackend = false;
    active = false;
    notifOn = true;
    cardSent = false;
    morningDone = false;
    eveningDone = false;
    points = 0;
    notifications.clear();
    notifyListeners();
  }

  void setPhoto(Uint8List? b) {
    photo = b;
    notifyListeners();
  }

  void update(void Function() change) {
    change();
    notifyListeners();
  }

  void setActive(bool v) {
    active = v;
    notifyListeners();
  }

  void toggleNotif(bool v) {
    notifOn = v;
    notifyListeners();
  }

  /// Jual di gerobak. Mengurangi stok dan menambah pendapatan.
  void sell(Map<String, int> qty, {required bool qris}) {
    var total = 0, cups = 0;
    for (final m in riderMenu) {
      final q = qty[m.name] ?? 0;
      if (q <= 0) continue;
      stock[m.name] = (stock[m.name] ?? 0) - q;
      total += q * m.price;
      cups += q;
    }
    cupsToday += cups;
    for (final m in riderMenu) {
      final q = qty[m.name] ?? 0;
      if (q > 0) soldMenu[m.name] = (soldMenu[m.name] ?? 0) + q;
    }
    if (qris) {
      qrisToday += total;
    } else {
      cashToday += total;
    }
    points += cups;
    notifyListeners();
  }

  void reportBroken(String menu, int n) {
    stock[menu] = ((stock[menu] ?? 0) - n).clamp(0, 999);
    broken[menu] = (broken[menu] ?? 0) + n;
    notifyListeners();
  }

  void refill(Map<String, int> qty) {
    qty.forEach((k, v) => stock[k] = (stock[k] ?? 0) + v);
    notifyListeners();
  }

  void accept(OnlineOrder o) {
    o.status = 'berjalan';
    notifyListeners();
  }

  void finish(OnlineOrder o) {
    o.status = 'selesai';
    orders.remove(o);
    doneOrders.insert(0, o);
    var parsed = 0;
    for (final part in o.items.split(',')) {
      final m = RegExp(r'(\d+)\s*[Xx]\s*(.+)').firstMatch(part.trim());
      if (m == null) continue;
      final n = int.parse(m.group(1)!);
      final name = m.group(2)!;
      for (final menu in riderMenu) {
        if (name.contains(menu.name)) {
          soldMenu[menu.name] = (soldMenu[menu.name] ?? 0) + n;
          parsed += n;
          break;
        }
      }
    }
    cupsToday += parsed == 0 ? 1 : parsed;
    qrisToday += o.total;
    points += 5;
    notifyListeners();
  }

  void reject(OnlineOrder o, String reason) {
    o.status = 'ditolak';
    o.reason = reason;
    orders.remove(o);
    doneOrders.insert(0, o);
    notifyListeners();
  }

  /// Dipanggil dari alur pelanggan saat pembayaran berhasil.
  void addOnline(String customer, String items, String point, int total) {
    final id = '${504 + orders.length + doneOrders.length}';
    orders.add(OnlineOrder(
        id: id,
        customer: customer,
        items: items,
        point: point,
        address: 'Telkom University Jakarta, Jl. Halimun Raya',
        total: total));
    notifications.insert(0, 'Pesanan baru dari $customer ($total)');
    notifyListeners();
  }

  void sendCard() {
    cardSent = true;
    cashDeposited = cashToday;
    notifyListeners();
  }

  void attend(bool morning) {
    if (morning) {
      morningDone = true;
    } else {
      eveningDone = true;
    }
    notifyListeners();
  }
}
