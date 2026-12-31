import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'menu_item.dart';

class Coupon {
  const Coupon(this.code, this.title, this.amount, this.minTotal);
  final String code, title;
  final int amount; // potongan dalam Rupiah
  final int minTotal; // belanja minimal
}

const coupons = [
  Coupon('KUYHEMAT', 'Potongan Rp5.000, min. belanja Rp20.000', 5000, 20000),
  Coupon('NGOPI10', 'Potongan Rp10.000, min. belanja Rp50.000', 10000, 50000),
  Coupon('KUYBARENG', 'Potongan Rp3.000, tanpa minimal', 3000, 0),
];

/// Keranjang belanja (satu objek yang dipakai bersama semua layar).
/// ChangeNotifier = kalau isinya berubah, layar yang "mendengarkan" ikut diperbarui.
class Cart extends ChangeNotifier {
  Cart._();
  static final Cart instance = Cart._();

  final Map<MenuItem, int> _items = {};

  String? _pendingCheckoutFingerprint;
  String? _pendingCheckoutKey;
  int _checkoutSequence = 0;

  String checkoutKeyFor({
    required String channel,
    required String customerSession,
  }) {
    final lines = _items.entries
        .map((e) => [e.key.effectiveSku, e.value])
        .toList()
      ..sort((a, b) => (a[0] as String).compareTo(b[0] as String));

    final fingerprint = jsonEncode({
      'session': customerSession,
      'channel': channel,
      'pointName': pointName.trim(),
      'pointAddress': pointAddress.trim(),
      'note': note.trim(),
      'couponCode': coupon?.code,
      'items': lines,
    });

    if (_pendingCheckoutFingerprint != fingerprint ||
        _pendingCheckoutKey == null) {
      _checkoutSequence++;
      _pendingCheckoutFingerprint = fingerprint;
      _pendingCheckoutKey =
          'chk_${DateTime.now().microsecondsSinceEpoch}_$_checkoutSequence';
    }

    return _pendingCheckoutKey!;
  }

  void completeCheckout(String key) {
    if (_pendingCheckoutKey == key) {
      _invalidateCheckout();
    }
  }

  void _invalidateCheckout() {
    _pendingCheckoutKey = null;
    _pendingCheckoutFingerprint = null;
  }

  // Titik antar & catatan
  String pointName = 'Lobi Gedung B';
  String pointAddress = 'Telkom University Jakarta, Jl. Halimun Raya';
  String note = 'tunggu di dekat meja satpam';

  Coupon? coupon;

  Map<MenuItem, int> get items => Map.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get count => _items.values.fold(0, (a, b) => a + b);
  int get total => _items.entries.fold(0, (a, e) => a + e.key.price * e.value);

  /// Potongan kupon (0 kalau belum memenuhi syarat).
  int get discount {
    final c = coupon;
    if (c == null || total < c.minTotal) return 0;
    return c.amount > total ? total : c.amount;
  }

  int get payable => total - discount;

  int qty(MenuItem m) => _items[m] ?? 0;

  void add(MenuItem m) {
    if (m.soldOut || qty(m) >= m.stock) return;
    _invalidateCheckout();
    _items[m] = qty(m) + 1;
    notifyListeners();
  }

  void remove(MenuItem m) {
    _invalidateCheckout();
    final q = qty(m);
    if (q <= 1) {
      _items.remove(m);
    } else {
      _items[m] = q - 1;
    }
    notifyListeners();
  }

  /// Mengisi keranjang dari daftar (untuk "Pesan Lagi").
  void fill(List<(MenuItem, int)> list) {
    _invalidateCheckout();
    _items.clear();
    for (final e in list) {
      _items[e.$1] = e.$2;
    }
    notifyListeners();
  }

  void setPoint(String name, String address, String newNote) {
    _invalidateCheckout();
    pointName = name;
    pointAddress = address;
    note = newNote;
    notifyListeners();
  }

  void setCoupon(Coupon? c) {
    _invalidateCheckout();
    coupon = c;
    notifyListeners();
  }

  void resetAccountState() {
    _invalidateCheckout();
    _items.clear();
    coupon = null;
    pointName = '';
    pointAddress = '';
    note = '';
    notifyListeners();
  }

  void clear() {
    _invalidateCheckout();
    _items.clear();
    coupon = null;
    notifyListeners();
  }
}
