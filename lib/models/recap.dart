import 'rider_state.dart';

/// Daftar menu untuk rekap (Rider 4 menu, Checker 5 menu).
const riderRecapMenus = ['Kopi Susu', 'Americano', 'Aren Latte', 'Matcha Latte'];
const checkerRecapMenus = [
  'Kopi Susu',
  'Americano',
  'Aren Latte',
  'Matcha Latte',
  'Ice Chocolate'
];
const recapPrice = {
  'Kopi Susu': 8000,
  'Americano': 8000,
  'Aren Latte': 10000,
  'Matcha Latte': 12000,
  'Ice Chocolate': 10000,
};

/// Tanggal "hari ini" di data demo (sama dengan Beranda: 02 Oktober 2026).
final DateTime recapToday = DateTime(2026, 10, 2);

const _bulan = [
  '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli',
  'Agustus', 'September', 'Oktober', 'November', 'Desember'
];
String monthName(int m) => _bulan[m];
String shortDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} ${_bulan[d.month].substring(0, 3)} ${d.year}';
String longDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} ${_bulan[d.month]} ${d.year}';
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Rekap penjualan satu hari: cup per menu, rusak per menu, QRIS dan cash.
class DayRecap {
  DayRecap(this.date, this.cups, this.broken, this.qris, this.cash);
  final DateTime date;
  final Map<String, int> cups, broken;
  final int qris, cash;

  int get totalCups => cups.values.fold(0, (a, b) => a + b);
  int get totalBroken => broken.values.fold(0, (a, b) => a + b);
  int get revenue =>
      cups.entries.fold(0, (a, e) => a + e.value * (recapPrice[e.key] ?? 0));
  int revenueOf(String menu) => (cups[menu] ?? 0) * (recapPrice[menu] ?? 0);
}

/// Satu transaksi dalam sehari (untuk daftar detail).
class Txn {
  const Txn(this.time, this.items, this.total, this.online);
  final String time;
  final Map<String, int> items;
  final int total;
  final bool online;
}

int _seed(DateTime d, int salt) {
  var x = d.year * 10000 + d.month * 100 + d.day + salt * 7919;
  x = (x * 1103515245 + 12345) & 0x7fffffff;
  x = (x * 1103515245 + 12345) & 0x7fffffff;
  return x >> 4;
}

/// Bagi [cups] ke menu supaya total harganya tepat [revenue].
Map<String, int> splitCups(int cups, int revenue, List<String> menus,
    {int salt = 0, DateTime? day}) {
  final w = [30, 22, 22, 26];
  final r = <String, int>{};
  var left = cups;
  for (var i = 0; i < menus.length; i++) {
    final n = i == menus.length - 1
        ? left
        : (cups * w[i % 4] / 100).round().clamp(0, left);
    r[menus[i]] = n;
    left -= n;
  }
  int total() => r.entries.fold(0, (a, e) => a + e.value * recapPrice[e.key]!);
  var guard = 0;
  while (total() != revenue && guard++ < 400) {
    final diff = revenue - total();
    if (diff > 0) {
      if (r['Kopi Susu']! > 0 && diff >= 4000) {
        r['Kopi Susu'] = r['Kopi Susu']! - 1;
        r['Matcha Latte'] = r['Matcha Latte']! + 1;
      } else if (r['Americano']! > 0 && diff >= 2000) {
        r['Americano'] = r['Americano']! - 1;
        r['Aren Latte'] = r['Aren Latte']! + 1;
      } else {
        break;
      }
    } else {
      if (r['Matcha Latte']! > 0 && diff <= -4000) {
        r['Matcha Latte'] = r['Matcha Latte']! - 1;
        r['Kopi Susu'] = r['Kopi Susu']! + 1;
      } else if (r['Aren Latte']! > 0 && diff <= -2000) {
        r['Aren Latte'] = r['Aren Latte']! - 1;
        r['Americano'] = r['Americano']! + 1;
      } else {
        break;
      }
    }
  }
  return r;
}

/// Rekap harian gerobak 503 (Rider): 02 Okt (live), 6 hari dari riwayat, sisanya data contoh.
List<DayRecap> riderRecap() {
  final s = RiderState.instance;
  final out = <DayRecap>[];
  out.add(DayRecap(
      recapToday,
      {for (final m in riderRecapMenus) m: s.soldMenu[m] ?? 0},
      {for (final m in riderRecapMenus) m: s.broken[m] ?? 0},
      s.qrisToday,
      s.cashToday));
  final known = <DateTime, SalesDay>{};
  var d = recapToday;
  for (final sd in s.days) {
    d = d.subtract(const Duration(days: 1));
    known[d] = sd;
  }
  d = recapToday.subtract(const Duration(days: 1));
  for (var i = 0; i < 32; i++) {
    final date = d.subtract(Duration(days: i));
    if (date.isBefore(DateTime(2026, 9, 1))) break;
    final sd = known[date];
    late final int cups, qris, cash;
    if (sd != null) {
      cups = sd.cups;
      qris = sd.qris;
      cash = sd.cash;
    } else {
      cups = 70 + _seed(date, 1) % 31;
      final rev = cups * 10000;
      qris = (rev * (70 + _seed(date, 2) % 20) / 100 / 1000).round() * 1000;
      cash = rev - qris;
    }
    final cupMap =
        splitCups(cups, qris + cash, riderRecapMenus, salt: 3, day: date);
    out.add(DayRecap(date, cupMap, {
      for (final m in riderRecapMenus)
        m: _seed(date, m.length) % 17 == 0 ? 1 : 0
    }, qris, cash));
  }
  return out;
}

const _otherCarts = ['504', '505', '506', '507'];

/// Rekap harian seluruh gerobak (Checker): 503 dari data rider + gerobak lain (data contoh).
List<DayRecap> checkerRecap() {
  final out = <DayRecap>[];
  for (final r in riderRecap()) {
    final cups = {for (final m in checkerRecapMenus) m: r.cups[m] ?? 0};
    final broken = {for (final m in checkerRecapMenus) m: r.broken[m] ?? 0};
    for (var c = 0; c < _otherCarts.length; c++) {
      for (var i = 0; i < checkerRecapMenus.length; i++) {
        final m = checkerRecapMenus[i];
        cups[m] = cups[m]! + 12 + _seed(r.date, c * 10 + i) % 14;
        if (_seed(r.date, c * 10 + i + 50) % 19 == 0) broken[m] = broken[m]! + 1;
      }
    }
    final rev = cups.entries.fold(0, (a, e) => a + e.value * recapPrice[e.key]!);
    final qris = (rev * 0.78 / 1000).round() * 1000;
    out.add(DayRecap(r.date, cups, broken, qris, rev - qris));
  }
  return out;
}

/// Daftar transaksi satu hari (dibuat dari cup per menu).
List<Txn> txnsOf(DayRecap d) {
  final pool = <String>[];
  final left = Map.of(d.cups);
  var i = _seed(d.date, 9);
  final menus = left.keys.toList();
  var remaining = d.totalCups;
  while (remaining > 0) {
    final m = menus[i % menus.length];
    i += 7;
    if ((left[m] ?? 0) > 0) {
      left[m] = left[m]! - 1;
      pool.add(m);
      remaining--;
    }
  }
  final out = <Txn>[];
  var k = 0, minute = 6 * 60 + 30;
  while (k < pool.length) {
    final n = (1 + _seed(d.date, k + 100) % 3).clamp(1, pool.length - k);
    final items = <String, int>{};
    for (var j = 0; j < n; j++) {
      items[pool[k + j]] = (items[pool[k + j]] ?? 0) + 1;
    }
    k += n;
    minute += 4 + _seed(d.date, k + 200) % 6;
    final total =
        items.entries.fold(0, (a, e) => a + e.value * recapPrice[e.key]!);
    final h = (minute ~/ 60).clamp(0, 23), mm = minute % 60;
    out.add(Txn(
        '${h.toString().padLeft(2, '0')}.${mm.toString().padLeft(2, '0')}',
        items,
        total,
        _seed(d.date, k + 300) % 5 == 0));
  }
  return out.reversed.toList();
}

/// Jumlahkan rekap beberapa hari (untuk rekap bulanan).
DayRecap sumRecap(List<DayRecap> list, DateTime date) {
  final cups = <String, int>{}, broken = <String, int>{};
  var qris = 0, cash = 0;
  for (final d in list) {
    d.cups.forEach((k, v) => cups[k] = (cups[k] ?? 0) + v);
    d.broken.forEach((k, v) => broken[k] = (broken[k] ?? 0) + v);
    qris += d.qris;
    cash += d.cash;
  }
  return DayRecap(date, cups, broken, qris, cash);
}

String rpf(int v) {
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}Rp$b';
}

