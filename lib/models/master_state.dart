import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'checker_state.dart';
import 'rider_state.dart';

/// Stok satu menu pada satu gerobak (sisa barang setelah absen sore).
class MasterItem {
  MasterItem(this.menu, this.received, this.sold, this.broken, this.checker,
      {int? current})
      : current = current ?? checker;
  final String menu;
  final int received, sold, broken;
  final int checker; // sisa menurut verifikasi checker / laporan rider
  int current; // sisa setelah diedit master

  int get gap => received - sold - broken - current; // selisih tanggungan rider
  bool get changed => current != checker;
}

/// Satu gerobak pada verifikasi sore. status: verified, edited, pending.
class MasterCart {
  MasterCart(this.no, this.rider, this.status, this.time, this.items,
      {this.verifier = 'Andi', this.absenTime = ''});
  final String no, rider, verifier, absenTime;
  String status;
  String time;
  final List<MasterItem> items;

  bool get unlocked => status != 'pending';
  int get back => items.fold(0, (a, i) => a + i.current);
  int get gap => items.fold(0, (a, i) => a + i.gap);
}

/// Satu baris riwayat perubahan (audit trail). Tidak bisa dihapus atau diubah.
class AuditEntry {
  const AuditEntry(this.id, this.date, this.time, this.cart, this.menu,
      this.before, this.after, this.note, this.who, this.verifier);
  final String id, date, time, cart, menu, note, who, verifier;
  final int before, after;
}

/// Data akun master (Pak Dimas, pemilik). Satu objek dipakai semua layar master.
class MasterState extends ChangeNotifier {
  MasterState._();
  static final MasterState instance = MasterState._();

  static const String pin = '123456'; // PIN demo
  static const String today = 'Senin 02 Oktober 2026';

  Uint8List? photo;
  String name = 'Dimas';
  String phone = '+62 812 3456 3890';
  bool notifOn = true;

  final List<MasterCart> carts = [
    MasterCart('503', 'Bang Dayat', 'verified', '17.20', [
      MasterItem('Kopi Susu', 15, 14, 0, 1),
      MasterItem('Americano', 15, 13, 1, 1),
      MasterItem('Aren Latte', 14, 12, 0, 1),
      MasterItem('Matcha Latte', 9, 9, 0, 0),
    ]),
    MasterCart('504', 'Bang Udin', 'verified', '17.32', [
      MasterItem('Kopi Susu', 15, 13, 0, 2),
      MasterItem('Americano', 15, 14, 0, 1),
      MasterItem('Aren Latte', 12, 10, 0, 2),
      MasterItem('Matcha Latte', 9, 8, 0, 1),
    ]),
    MasterCart('506', 'Bang Fajar', 'edited', '17.48', [
      MasterItem('Kopi Susu', 15, 14, 0, 1),
      MasterItem('Americano', 15, 14, 0, 1),
      MasterItem('Aren Latte', 10, 9, 0, 1),
      MasterItem('Matcha Latte', 10, 8, 1, 2, current: 1),
    ]),
    MasterCart(
        '507',
        'Bang Rian',
        'pending',
        '17.10',
        [
          MasterItem('Kopi Susu', 15, 13, 0, 2),
          MasterItem('Americano', 15, 14, 0, 1),
          MasterItem('Aren Latte', 10, 10, 0, 0),
        ],
        absenTime: '17.10'),
  ];

  final List<AuditEntry> audit = [
    const AuditEntry(
        'AUD-1002-0506',
        'Senin 02 Oktober 2026',
        '17.48',
        '506',
        'Matcha Latte',
        2,
        1,
        '1 cup tumpah saat bongkar, foto menyusul',
        'Pak Dimas (Master)',
        'Andi'),
    const AuditEntry(
        'AUD-1001-0505',
        'Minggu 01 Oktober 2026',
        '17.55',
        '505',
        'Ice Chocolate',
        3,
        5,
        'Salah hitung saat verifikasi sore',
        'Pak Dimas (Master)',
        'Sari'),
  ];

  /// Aktivitas terakhir di Beranda (yang terbaru di atas).
  final List<(String, String, bool)> activities = [
    ('Kamu mengedit stok gerobak 506', '17.48', true),
    ('Andi memverifikasi absen sore 504', '17.32', false),
  ];

  void resetAccountState() {
    photo = null;
    name = '';
    phone = '';
    notifOn = true;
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

  MasterCart cart(String no) => carts.firstWhere((c) => c.no == no);

  int get doneCount => carts.where((c) => c.unlocked).length;
  int get editableCount => doneCount;
  int get backTotal =>
      carts.where((c) => c.unlocked).fold(0, (a, c) => a + c.back);
  int get gapTotal =>
      carts.where((c) => c.unlocked).fold(0, (a, c) => a + c.gap);
  int get editedToday => carts.where((c) => c.status == 'edited').length;
  int get historyToday => audit.where((a) => a.date == today).length;

  String _now() {
    final n = DateTime.now();
    return '${n.hour.toString().padLeft(2, '0')}.${n.minute.toString().padLeft(2, '0')}';
  }

  /// Simpan perubahan stok gerobak ([values] = sisa baru per menu).
  /// Mengembalikan baris audit pertama (untuk layar sukses).
  AuditEntry applyEdit(MasterCart c, Map<String, int> values, String note) {
    final t = _now();
    final base = 'AUD-1002-${c.no.padLeft(4, '0')}';
    final used = audit.where((a) => a.id.startsWith(base)).length;
    final id = used == 0 ? base : '$base-${used + 1}';
    final made = <AuditEntry>[];
    for (final i in c.items) {
      final v = values[i.menu] ?? i.current;
      if (v == i.current) continue;
      made.add(AuditEntry(id, today, t, c.no, i.menu, i.current, v, note,
          'Pak Dimas (Master)', c.verifier));
      i.current = v;
    }
    for (final a in made.reversed) {
      audit.insert(0, a);
    }
    c.status = 'edited';
    c.time = t;
    activities.insert(0, ('Kamu mengedit stok gerobak ${c.no}', t, true));
    final cs = CheckerState.instance;
    cs.notices.insert(0,
        'Master mengedit stok gerobak ${c.no} ($id). Cek riwayat perubahan.');
    cs.update(() {});
    final rs = RiderState.instance;
    if (c.no == rs.cart) {
      rs.update(() => rs.notifications
          .insert(0, 'Master mengoreksi stok sore gerobak ${c.no} ($id).'));
    }
    notifyListeners();
    return made.first;
  }

  /// Pengingat ke checker untuk gerobak yang belum diverifikasi.
  void remindChecker(MasterCart c) {
    CheckerState.instance.notices.insert(0,
        'Master mengingatkan: verifikasi absen sore gerobak ${c.no} belum selesai.');
    CheckerState.instance.update(() {});
  }
}
