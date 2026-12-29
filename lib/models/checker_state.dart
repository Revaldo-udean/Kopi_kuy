import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'rider_state.dart';

/// Menu gudang (checker punya 5 menu, rider 4).
class CheckerMenu {
  const CheckerMenu(this.name, this.price);
  final String name;
  final int price;
}

const checkerMenu = <CheckerMenu>[
  CheckerMenu('Kopi Susu', 8000),
  CheckerMenu('Americano', 8000),
  CheckerMenu('Aren Latte', 10000),
  CheckerMenu('Matcha Latte', 12000),
  CheckerMenu('Ice Chocolate', 10000),
];

int priceOf(String n) => checkerMenu
    .firstWhere((m) => m.name == n, orElse: () => const CheckerMenu('', 0))
    .price;

/// Pengajuan stok besok dari rider.
class StockOrder {
  StockOrder({
    required this.cart,
    required this.rider,
    required this.time,
    required this.qty,
    this.tag = 'Baru',
    this.status = 'menunggu',
    this.note = '',
  });
  final String cart, rider, time;
  Map<String, int> qty;
  String tag; // Stok kurang / Baru / Diubah
  String status; // menunggu, disetujui, ditolak
  String note;
  int get cups => qty.values.fold(0, (a, b) => a + b);
  int get total => qty.entries.fold(0, (a, e) => a + e.value * priceOf(e.key));
}

/// Pengajuan refill dari rider.
class RefillReq {
  RefillReq({
    required this.cart,
    required this.rider,
    required this.summary,
    required this.qty,
    this.urgent = false,
    this.status = 'menunggu',
    this.handover = 'Rider ambil',
    this.location = 'Taman Suropati',
  });
  final String cart, rider, summary, location;
  final Map<String, int> qty;
  bool urgent;
  String status; // menunggu, diantar, selesai, ditolak
  String handover;
  int get total => qty.entries.fold(0, (a, e) => a + e.value * priceOf(e.key));
}

/// Laporan barang rusak dari rider.
class DamageReport {
  DamageReport({
    required this.cart,
    required this.rider,
    required this.menu,
    required this.type,
    required this.note,
    required this.time,
    this.status = 'menunggu',
  });
  final String cart, rider, menu, type, note, time;
  String status; // menunggu, disetujui, ditolak
}

/// Absen rider (pagi/sore) yang perlu diverifikasi.
class AttendanceEntry {
  AttendanceEntry({
    required this.cart,
    required this.rider,
    this.morningTime,
    this.eveningTime,
    this.morningStatus = 'belum',
    this.eveningStatus = 'belum',
  });
  final String cart, rider;
  String? morningTime, eveningTime;
  String morningStatus; // belum, menunggu, diverifikasi, dikembalikan
  String eveningStatus;
}

/// Catatan input stok gudang.
class StockLog {
  StockLog(this.time, this.text);
  final String time, text;
}

/// QR absen yang dibuat checker (berlaku beberapa menit).
class AbsenQr {
  AbsenQr(this.morning, this.code, this.expires);
  final bool morning;
  final String code;
  final DateTime expires;
  bool get valid => DateTime.now().isBefore(expires);
}

/// Data checker (Andi, Gudang Kopi Kuy). Satu objek dipakai semua layar checker.
class CheckerState extends ChangeNotifier {
  CheckerState._();
  static final CheckerState instance = CheckerState._();

  Uint8List? photo; // foto profil
  String name = 'Andi';
  String? assignedWarehouseCode;
  String phone = '+62 812 3456 3890';
  bool notifOn = true;

  final Map<String, int> warehouse = {
    'Kopi Susu': 120,
    'Americano': 90,
    'Aren Latte': 64,
    'Matcha Latte': 9,
    'Ice Chocolate': 40,
  };

  final List<StockOrder> stockOrders = [
    StockOrder(
        cart: '503',
        rider: 'Dayat',
        time: '19.12',
        tag: 'Stok kurang',
        note: '',
        qty: {
          'Kopi Susu': 15,
          'Americano': 15,
          'Aren Latte': 15,
          'Matcha Latte': 15,
          'Ice Chocolate': 15
        }),
    StockOrder(cart: '504', rider: 'Udin', time: '19.30', tag: 'Baru', qty: {
      'Kopi Susu': 15,
      'Americano': 15,
      'Aren Latte': 15,
      'Matcha Latte': 15
    }),
    StockOrder(cart: '506', rider: 'Fajar', time: '19.48', tag: 'Diubah', qty: {
      'Kopi Susu': 15,
      'Americano': 15,
      'Aren Latte': 10,
      'Matcha Latte': 10
    }),
    StockOrder(
        cart: '505',
        rider: 'Joko',
        time: '18.40',
        status: 'disetujui',
        qty: {
          'Kopi Susu': 12,
          'Americano': 12,
          'Aren Latte': 12,
          'Matcha Latte': 12
        }),
  ];
  final List<String> notSent = ['507 Bang Rian'];

  final List<RefillReq> refills = [
    RefillReq(
        cart: '503',
        rider: 'Dayat',
        summary: 'Kopi Susu sisa 2, Americano sisa 4 · 15 cup · 2 menit lalu',
        qty: {'Kopi Susu': 10, 'Americano': 5},
        urgent: true),
    RefillReq(
        cart: '504',
        rider: 'Udin',
        summary: 'Aren Latte sisa 3 · 10 cup · 9 menit lalu',
        qty: {'Aren Latte': 10}),
    RefillReq(
        cart: '506',
        rider: 'Fajar',
        summary: 'Matcha Latte 5 cup · Diantar Mas Joko · tiba ±8 menit',
        qty: {'Matcha Latte': 5},
        status: 'diantar'),
    for (final r in const ['Bang Rian', 'Bang Joko', 'Bang Udin', 'Bang Dayat'])
      RefillReq(
          cart: '5xx',
          rider: r.replaceFirst('Bang ', ''),
          summary: 'Refill selesai',
          qty: {'Kopi Susu': 5},
          status: 'selesai'),
  ];

  final List<DamageReport> reports = [
    DamageReport(
        cart: '503',
        rider: 'Dayat',
        menu: 'Kopi Susu',
        type: 'Pecah',
        note: 'Tutup lepas saat lewat jalan berlubang',
        time: '10.24'),
  ];

  final List<AttendanceEntry> attendance = [
    AttendanceEntry(
        cart: '503',
        rider: 'Dayat',
        morningTime: '06.42',
        eveningTime: '17.05',
        morningStatus: 'menunggu',
        eveningStatus: 'menunggu'),
    AttendanceEntry(
        cart: '504',
        rider: 'Udin',
        morningTime: '06.55',
        morningStatus: 'menunggu'),
    AttendanceEntry(
        cart: '506',
        rider: 'Fajar',
        morningTime: '06.30',
        morningStatus: 'diverifikasi'),
    AttendanceEntry(cart: '507', rider: 'Rian'),
  ];

  final List<StockLog> stockLog = [
    StockLog(
        'Kemarin 16.40', 'Masuk +60 Kopi Susu, +40 Americano dari supplier'),
  ];
  AbsenQr? qrMorning, qrEvening;

  /// Pemberitahuan dari akun Master (pengingat, perubahan stok).
  final List<String> notices = [];

  // Angka dasar untuk dashboard.
  final int baseSales = 1240000;

  int get pendingStock =>
      stockOrders.where((o) => o.status == 'menunggu').length;
  int get pendingRefill => refills.where((r) => r.status == 'menunggu').length;
  int get pendingReports => reports.where((r) => r.status == 'menunggu').length;
  int get pendingAbsen => attendance
      .where(
          (a) => a.morningStatus == 'menunggu' || a.eveningStatus == 'menunggu')
      .length;
  int get totalPending =>
      pendingStock + pendingRefill + pendingReports + pendingAbsen;

  void setPhoto(Uint8List? b) {
    photo = b;
    notifyListeners();
  }

  String _now() {
    final n = DateTime.now();
    return '${n.hour.toString().padLeft(2, '0')}.${n.minute.toString().padLeft(2, '0')}';
  }

  /// Input stok gudang. [replace] = true berarti koreksi (jumlah diganti), false = stok masuk (ditambah).
  void inputWarehouse(Map<String, int> qty,
      {required bool replace, String note = ''}) {
    final parts = <String>[];
    qty.forEach((k, v) {
      if (v < 0 || (!replace && v == 0)) return;
      if (replace) {
        warehouse[k] = v;
        parts.add('$k jadi $v');
      } else {
        warehouse[k] = (warehouse[k] ?? 0) + v;
        parts.add('+$v $k');
      }
    });
    if (parts.isNotEmpty) {
      stockLog.insert(
          0,
          StockLog('Hari ini ${_now()}',
              '${replace ? 'Koreksi' : 'Masuk'} ${parts.join(', ')}${note.isEmpty ? '' : ' ($note)'}'));
    }
    notifyListeners();
  }

  /// Buat QR absen baru (berlaku 10 menit). Kode lama langsung tidak berlaku.
  AbsenQr createQr(bool morning) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = math.Random();
    final b = StringBuffer();
    for (var i = 0; i < 4; i++) {
      b.write(chars[rnd.nextInt(chars.length)]);
    }
    final code = 'ABS-${morning ? 'P' : 'S'}-${_now().replaceAll('.', '')}-$b';
    final qr =
        AbsenQr(morning, code, DateTime.now().add(const Duration(minutes: 10)));
    if (morning) {
      qrMorning = qr;
    } else {
      qrEvening = qr;
    }
    notifyListeners();
    return qr;
  }

  AbsenQr? activeQr(bool morning) {
    final q = morning ? qrMorning : qrEvening;
    return (q != null && q.valid) ? q : null;
  }

  void update(void Function() change) {
    change();
    notifyListeners();
  }

  // ---- Dari sisi Rider ----

  /// Rider mengajukan stok besok. Menggantikan pengajuan menunggu milik gerobak yang sama.
  void addStockOrder(String cart, String rider, Map<String, int> qty) {
    final clean = {
      for (final e in qty.entries)
        if (e.value > 0) e.key: e.value
    };
    stockOrders.removeWhere((o) => o.cart == cart && o.status == 'menunggu');
    final now = DateTime.now();
    stockOrders.insert(
        0,
        StockOrder(
            cart: cart,
            rider: rider,
            time:
                '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}',
            qty: clean,
            tag: 'Baru'));
    notSent.removeWhere((e) => e.startsWith(cart));
    notifyListeners();
  }

  void addRefill(String cart, String rider, Map<String, int> qty) {
    final clean = {
      for (final e in qty.entries)
        if (e.value > 0) e.key: e.value
    };
    refills.removeWhere((r) => r.cart == cart && r.status == 'menunggu');
    refills.insert(
        0,
        RefillReq(
            cart: cart,
            rider: rider,
            summary:
                '${clean.entries.map((e) => '${e.key} ${e.value}').join(', ')} · baru saja',
            qty: clean,
            urgent: true));
    notifyListeners();
  }

  void addReport(
      String cart, String rider, String menu, String type, String note) {
    final now = DateTime.now();
    reports.insert(
        0,
        DamageReport(
            cart: cart,
            rider: rider,
            menu: menu,
            type: type,
            note: note.isEmpty ? '-' : note,
            time:
                '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}'));
    notifyListeners();
  }

  void riderAttended(String cart, String rider, bool morning) {
    final now = DateTime.now();
    final t =
        '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}';
    var e = attendance.where((a) => a.cart == cart).firstOrNull;
    if (e == null) {
      e = AttendanceEntry(cart: cart, rider: rider);
      attendance.insert(0, e);
    }
    if (morning) {
      e.morningTime = t;
      e.morningStatus = 'menunggu';
    } else {
      e.eveningTime = t;
      e.eveningStatus = 'menunggu';
    }
    notifyListeners();
  }

  // ---- Keputusan checker (kabar ke rider) ----

  void _tellRider(String cart, String message) {
    if (cart == RiderState.instance.cart) {
      RiderState.instance.update(() {
        RiderState.instance.notifications.insert(0, message);
      });
    }
  }

  void approveStock(StockOrder o) {
    o.status = 'disetujui';
    o.qty.forEach((k, v) {
      warehouse[k] = ((warehouse[k] ?? 0) - v).clamp(0, 9999);
    });
    _tellRider(o.cart, 'Pesanan stok besok disetujui checker (${o.cups} cup).');
    notifyListeners();
  }

  void rejectStock(StockOrder o, String reason) {
    o.status = 'ditolak';
    o.note = reason;
    _tellRider(o.cart, 'Pesanan stok besok ditolak checker: $reason');
    notifyListeners();
  }

  void approveRefill(RefillReq r) {
    r.status = 'diantar';
    r.qty.forEach((k, v) {
      warehouse[k] = ((warehouse[k] ?? 0) - v).clamp(0, 9999);
    });
    _tellRider(r.cart, 'Refill disetujui checker (${r.handover}).');
    notifyListeners();
  }

  void rejectRefill(RefillReq r) {
    r.status = 'ditolak';
    _tellRider(r.cart, 'Refill ditolak checker.');
    notifyListeners();
  }

  void approveReport(DamageReport d) {
    d.status = 'disetujui';
    if (d.cart == RiderState.instance.cart) {
      RiderState.instance.reportBroken(d.menu, 1);
    }
    _tellRider(d.cart, 'Laporan rusak "${d.menu}" disetujui checker.');
    notifyListeners();
  }

  void rejectReport(DamageReport d, String reason) {
    d.status = 'ditolak';
    _tellRider(d.cart,
        'Peringatan dari checker: Laporan "${d.menu}" ditolak: $reason. Harap foto ulang dengan bukti yang lebih jelas.');
    notifyListeners();
  }

  void verifyAttendance(AttendanceEntry a, bool morning, bool ok) {
    if (morning) {
      a.morningStatus = ok ? 'diverifikasi' : 'dikembalikan';
    } else {
      a.eveningStatus = ok ? 'diverifikasi' : 'dikembalikan';
    }
    _tellRider(
        a.cart,
        ok
            ? 'Absen ${morning ? 'pagi' : 'sore'} diverifikasi checker.'
            : 'Absen ${morning ? 'pagi' : 'sore'} dikembalikan checker, mohon periksa ulang.');
    notifyListeners();
  }
}
