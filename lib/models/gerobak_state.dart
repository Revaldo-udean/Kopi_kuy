import 'package:flutter/foundation.dart';

/// Data gerobak yang bisa dipilih untuk Antar Kuy.
class GerobakInfo {
  const GerobakInfo(this.no, this.rider, this.distance, this.eta, this.active);
  final String no, rider, distance, eta;
  final bool active;
}

const gerobakList = <GerobakInfo>[
  GerobakInfo('503', 'Bang Dayat', '350 m', '4 menit', true),
  GerobakInfo('504', 'Bang Udin', '700 m', '8 menit', true),
  GerobakInfo('506', 'Bang Fajar', '1,1 km', '12 menit', true),
  GerobakInfo('507', 'Bang Rian', '1,4 km', '15 menit', false),
];

/// Status pesanan Antar Kuy: kalau gerobak belum dipilih sampai hitung mundur habis,
/// pesanan dibatalkan otomatis.
class GerobakState extends ChangeNotifier {
  GerobakState._();
  static final GerobakState instance = GerobakState._();

  static const Duration timeout = Duration(minutes: 5);

  GerobakInfo? gerobak;
  DateTime deadline = DateTime.now().add(timeout);
  bool cancelled = false;

  /// true kalau pesanan yang sedang dibuat adalah Antar Kuy (gerobak dipilih setelah keranjang).
  bool antarKuy = false;

  /// Mulai pesanan Antar Kuy baru (hitung mundur dari awal, gerobak belum dipilih).
  void resetAccountState() {
    gerobak = null;
    deadline = DateTime.now().add(timeout);
    cancelled = false;
    antarKuy = false;
    notifyListeners();
  }

  void start() {
    gerobak = null;
    cancelled = false;
    deadline = DateTime.now().add(timeout);
    notifyListeners();
  }

  Duration get remaining {
    final d = deadline.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  bool get expired => gerobak == null && remaining == Duration.zero;

  void choose(GerobakInfo g) {
    gerobak = g;
    antarKuy = false;
    notifyListeners();
  }

  void cancel() {
    cancelled = true;
    antarKuy = false;
    notifyListeners();
  }
}
