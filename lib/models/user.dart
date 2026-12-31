import 'dart:typed_data';

import 'package:flutter/foundation.dart';

class PointEntry {
  const PointEntry(this.title, this.date, this.delta);
  final String title, date;
  final int delta;
}

class Reward {
  const Reward(this.title, this.cost);
  final String title;
  final int cost;
}

const rewards = [
  Reward('Diskon Rp10.000', 300),
  Reward('Upgrade ukuran gratis', 150),
  Reward('1 Aren Latte gratis', 500),
];

/// Data pengguna (nama, nomor HP, poin). Satu objek dipakai semua layar.
class UserProfile extends ChangeNotifier {
  UserProfile._();
  static final UserProfile instance = UserProfile._();

  Uint8List? photo; // foto profil (null = pakai huruf awal)
  String name = 'Revaldo';
  String phone = '+62 812 3456 7890';
  int points = 1250;
  final List<PointEntry> history = [
    const PointEntry('Pesanan KK-0291', '27 Okt 2026', 52),
    const PointEntry('Pesanan KK-0277', '25 Okt 2026', 15),
    const PointEntry('Bonus Kuy Bareng!', '20 Okt 2026', 100),
  ];

  String get initial => name.isEmpty ? '?' : name[0].toUpperCase();

  String get pointsText {
    final s = points.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }

  void resetAccountState() {
    photo = null;
    name = '';
    phone = '';
    points = 0;
    history.clear();
    notifyListeners();
  }

  void setPhoto(Uint8List? b) {
    photo = b;
    notifyListeners();
  }

  void update({String? newName, String? newPhone}) {
    if (newName != null && newName.trim().isNotEmpty) name = newName.trim();
    if (newPhone != null && newPhone.trim().isNotEmpty) phone = newPhone.trim();
    notifyListeners();
  }

  /// Menukar poin. Mengembalikan false kalau poin tidak cukup.
  bool redeem(Reward r) {
    if (points < r.cost) return false;
    points -= r.cost;
    history.insert(0, PointEntry('Tukar: ${r.title}', 'Hari ini', -r.cost));
    notifyListeners();
    return true;
  }
}
