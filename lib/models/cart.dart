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

  MenuItem? _storedItem(MenuItem item) {
    final id = item.productId;

    for (final existing in _items.keys) {
      if (id == null) {
        if (identical(existing, item)) return existing;
      } else if (existing.productId?.toLowerCase() == id.toLowerCase()) {
        return existing;
      }
    }

    return null;
  }

  bool _hasIdentityConflict(MenuItem item) {
    for (final existing in _items.keys) {
      final sameId = item.productId != null &&
          existing.productId?.toLowerCase() == item.productId!.toLowerCase();

      final sameSku = existing.effectiveSku == item.effectiveSku;

      if (sameId && !sameSku) return true;

      if (sameSku && !sameId && !identical(existing, item)) {
        return true;
      }
    }

    return false;
  }

  /// Replace authoritative metadata without changing demand.
  /// A stock reduction does not silently reduce cart quantity.
  bool refreshProductMetadata(MenuItem item) {
    if (item.productId == null || _hasIdentityConflict(item)) {
      return false;
    }

    final stored = _storedItem(item);

    if (stored == null) return false;

    final quantity = _items.remove(stored)!;
    _items[item] = quantity;

    // Price and stock are not part of the order demand fingerprint.
    notifyListeners();
    return true;
  }

  /// Apply authoritative metadata as one notification.
  /// Never modify quantities or the pending checkout fingerprint.
  void reconcileProductMetadata(Iterable<MenuItem> products) {
    final replacements = <MenuItem, MenuItem>{};

    for (final product in products) {
      if (product.productId == null || _hasIdentityConflict(product)) {
        continue;
      }

      final stored = _storedItem(product);
      if (stored == null) continue;

      if (stored.price == product.price &&
          stored.stock == product.stock &&
          stored.name == product.name &&
          stored.category == product.category &&
          stored.image == product.image &&
          listEquals(stored.colors, product.colors)) {
        continue;
      }

      replacements[stored] = product;
    }

    if (replacements.isEmpty) return;

    final updated = <MenuItem, int>{
      for (final entry in _items.entries)
        (replacements[entry.key] ?? entry.key): entry.value,
    };

    _items
      ..clear()
      ..addAll(updated);

    notifyListeners();
  }

  List<List<Object?>> _identityLines(
    Iterable<MapEntry<MenuItem, int>> entries,
  ) {
    return entries
        .map<List<Object?>>((entry) => [
              entry.key.productId?.toLowerCase(),
              entry.key.effectiveSku,
              entry.value,
            ])
        .toList()
      ..sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));
  }

  /// Replace a fully validated authoritative reorder.
  /// Identical logical demand retains the pending checkout key.
  void replaceAuthoritativeDemand(List<(MenuItem, int)> list) {
    final replacement = <MenuItem, int>{};
    final ids = <String>{};
    final skus = <String>{};

    for (final entry in list) {
      final item = entry.$1;
      final quantity = entry.$2;
      final id = item.productId?.toLowerCase();
      final sku = item.effectiveSku;

      if (id == null ||
          !RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
          ).hasMatch(id) ||
          sku.isEmpty ||
          sku != sku.trim() ||
          quantity <= 0 ||
          quantity > item.stock ||
          quantity > 9007199254740991 ||
          !ids.add(id) ||
          !skus.add(sku)) {
        throw ArgumentError('Invalid authoritative reorder');
      }

      replacement[item] = quantity;
    }

    if (replacement.isEmpty) {
      throw ArgumentError('Empty authoritative reorder');
    }

    final before = jsonEncode(_identityLines(_items.entries));
    final after = jsonEncode(_identityLines(replacement.entries));

    if (before != after) {
      _invalidateCheckout();
    }

    _items
      ..clear()
      ..addAll(replacement);

    notifyListeners();
  }

  String? _pendingCheckoutFingerprint;
  String? _pendingCheckoutKey;
  int _checkoutSequence = 0;

  String checkoutKeyFor({
    required String channel,
    required String customerSession,
  }) {
    final lines = _identityLines(_items.entries);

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

  int qty(MenuItem m) {
    final stored = _storedItem(m);
    return stored == null ? 0 : (_items[stored] ?? 0);
  }

  void add(MenuItem m) {
    if (_hasIdentityConflict(m)) return;

    final stored = _storedItem(m);
    final current = stored ?? m;
    final quantity = qty(current);

    if (current.soldOut || quantity >= current.stock) return;

    _invalidateCheckout();
    _items[current] = quantity + 1;
    notifyListeners();
  }

  void remove(MenuItem m) {
    MenuItem? exact;

    for (final existing in _items.keys) {
      if (identical(existing, m)) {
        exact = existing;
        break;
      }
    }

    if (exact == null && _hasIdentityConflict(m)) return;

    final stored = exact ?? _storedItem(m);
    if (stored == null) return;

    final quantity = _items[stored]!;

    _invalidateCheckout();

    if (quantity <= 1) {
      _items.remove(stored);
    } else {
      _items[stored] = quantity - 1;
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
