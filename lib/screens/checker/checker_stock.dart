import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/services/api_client.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/session_storage.dart';

typedef JsonRow = Map<String, dynamic>;

String _id(Object? value) {
  if (value is! String || value.trim().isEmpty) {
    throw const FormatException('Identitas gudang atau saldo tidak valid.');
  }
  return value;
}

class StockScope {
  const StockScope(this.user, this.warehouse, this.code, this.location);
  final String user, warehouse, code, location;

  factory StockScope.parse(String user, JsonRow response) {
    final data = response['data'];
    final rows = data is Map ? data['warehouseAssignments'] : null;
    if (rows is! List || rows.length != 1 || rows.single is! Map) {
      throw StateError('Harus ada tepat satu penugasan gudang aktif.');
    }
    final wh = rows.single['warehouse'];
    final loc = wh is Map ? wh['inventoryLocation'] : null;
    if (wh is! Map || loc is! Map) {
      throw StateError('Lokasi gudang belum tersedia.');
    }
    return StockScope(_id(user), _id(wh['id']), _id(wh['code']), _id(loc['id']));
  }

  String get scope => jsonEncode([user, warehouse, location]);
}

class CheckerStock {
  CheckerStock(this.owner);
  final StockScope owner;
  final ids = <String, String>{};
  final onHand = <String, int>{};
  final held = <String, int>{};
  final _versions = <String, String>{};
  final _expiries = <String, String>{};
  final multiple = <String>{};

  int available(String name) => (onHand[name] ?? 0) - (held[name] ?? 0);

  factory CheckerStock.parse(StockScope owner, List rows) {
    if (rows.length >= 200) {
      throw StateError('Saldo mungkin terpotong. Perlu pagination sebelum input.');
    }
    final s = CheckerStock(owner);
    final seen = <String>{};
    final productIds = <String, String>{};
    final ordered = List<dynamic>.of(rows);
    ordered.sort((a, b) =>
        (a is Map ? a['id'].toString() : '').compareTo(
            b is Map ? b['id'].toString() : ''));
    for (final row in ordered) {
      if (row is! Map || row['locationId'] != owner.location) {
        throw StateError('Lokasi saldo tidak sesuai penugasan.');
      }
      if (row['bucket'] != 'AVAILABLE') continue;
      final batch = row['batch'];
      final product = batch is Map ? batch['product'] : null;
      if (batch is! Map || product is! Map) {
        throw const FormatException('Data produk tidak lengkap.');
      }
      final name = _id(product['name']);
      final productId = _id(product['id']);
      final id = _id(row['id']);
      final oh = int.tryParse(row['quantityOnHand'].toString());
      final h = int.tryParse(row['quantityHeld'].toString());
      if (oh == null || h == null || h < 0 || oh < h || !seen.add(id) ||
          productIds.putIfAbsent(name, () => productId) != productId) {
        throw StateError('Saldo tidak valid atau produk ambigu: $name.');
      }
      final exp = batch['expiresAt']?.toString() ?? '9999-12-31';
      if (DateTime.parse(exp).isBefore(DateTime.now().toUtc())) continue;
      if (s.ids.containsKey(name)) s.multiple.add(name);
      if (!s.ids.containsKey(name) || exp.compareTo(s._expiries[name]!) < 0) {
        s.ids[name] = id;
        s._expiries[name] = exp;
      }
      s.onHand[name] = (s.onHand[name] ?? 0) + oh;
      s.held[name] = (s.held[name] ?? 0) + h;
      s._versions[name] = (s._versions[name] ?? '') +
          jsonEncode([id, oh, h, row['updatedAt'], exp]);
    }
    return s;
  }

  void checkChange(String name, int value, bool replace) {
    if (!ids.containsKey(name)) throw StateError('Saldo $name belum tersedia.');
    if (replace && multiple.contains(name)) {
      throw StateError('Koreksi $name perlu pemilihan batch. Tidak dikirim.');
    }
    if (replace && value < held[name]!) {
      throw StateError('$name ditahan ${held[name]} cup.');
    }
    if (value < 0 || value > 2147483647 ||
        (!replace && value + onHand[name]! > 2147483647)) {
      throw StateError('Jumlah $name di luar batas.');
    }
  }

  void checkFresh(CheckerStock latest, Iterable<String> names) {
    if (latest.owner.scope != owner.scope) {
      throw StateError('Akun atau penugasan berubah. Buka ulang halaman.');
    }
    for (final name in names) {
      if (_versions[name] != latest._versions[name] ||
          ids[name] != latest.ids[name]) {
        throw StateError('Saldo $name berubah. Cek ulang sebelum menyimpan.');
      }
    }
  }
}

Future<CheckerStock> readCheckerStock(ApiClient api, String token) async {
  final me = await AuthService(api).me(token);
  if (!me.hasRole('CHECKER')) throw StateError('Perlu akun Checker.');
  final scope = StockScope.parse(me.userId,
      await api.get('/inventory/my-assignments', token: token));
  final response = await api.get(
    '/inventory/balances?warehouseId=${Uri.encodeQueryComponent(scope.warehouse)}&limit=200',
    token: token,
  );
  final rows = response['data'];
  if (rows is! List) throw const FormatException('Saldo gudang tidak valid.');
  return CheckerStock.parse(scope, rows);
}

Future<String> checkerStockToken() async {
  final token = await SessionStorage().readValidToken();
  if (token == null) throw StateError('Sesi Checker tidak tersedia.');
  return token;
}

// Durable client journal. The API commits one product per request, not a batch.
// Persist the exact body BEFORE sending, and remove only acknowledged entries.
class StockQueue {
  StockQueue(this.scope, this.replace, this.lines);
  final String scope;
  final bool replace;
  final List<JsonRow> lines;
  bool _busy = false;

  factory StockQueue.create(CheckerStock stock, Map<String, int> qty,
      bool replace, String reason) {
    final random = Random.secure();
    final batch = List.generate(16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    final lines = <JsonRow>[];
    for (final entry in qty.entries) {
      final name = entry.key;
      if (!replace && entry.value == 0) continue;
      stock.checkChange(name, entry.value, replace);
      final delta = entry.value - (replace ? stock.onHand[name]! : 0);
      if (delta == 0) continue;
      lines.add({
        'name': name, 'value': entry.value,
        'before': stock.onHand[name], 'held': stock.held[name],
        'body': {
          'operationKey': 'adj-$batch-${lines.length}',
          'balanceId': stock.ids[name]!,
          'deltaOnHand': delta, 'deltaHeld': 0, 'reason': reason,
        },
      });
    }
    if (lines.isEmpty) throw StateError('Tidak ada perubahan stok.');
    return StockQueue(stock.owner.scope, replace, lines);
  }

  String encode() => jsonEncode({
    'scope': scope, 'replace': replace, 'lines': lines,
  });

  factory StockQueue.restore(String raw, CheckerStock stock) {
    final obj = jsonDecode(raw) as JsonRow;
    if (obj['scope'] != stock.owner.scope) {
      throw StateError('Ada transaksi dari gudang lain. Cek ke admin.');
    }
    final lines = (obj['lines'] as List).cast<JsonRow>().toList();
    if (lines.isEmpty) throw const FormatException('Antrean kosong.');
    final seen = <String>{};
    for (final line in lines) {
      final body = line['body'] as JsonRow;
      final name = _id(line['name']);
      if (!seen.add(name) || line['value'] is! int ||
          line['before'] is! int || line['held'] is! int ||
          body['operationKey'] is! String || body['balanceId'] is! String ||
          body['reason'] is! String || body['deltaHeld'] != 0 ||
          body['deltaOnHand'] is! int) {
        throw const FormatException('Transaksi tertunda tidak valid.');
      }
    }
    return StockQueue(stock.owner.scope, obj['replace'] as bool, lines);
  }

  // Never recompute an old correction against today's balance. If the
  // receipt was lost, only replay a changed correction after finding its
  // exact committed movement. Unknown outcomes stay parked for review.
  Future<void> checkResume(CheckerStock current,
      Future<List> Function(String balanceId) movements) async {
    if (current.owner.scope != scope) throw StateError('Penugasan berubah.');
    for (final item in lines) {
      final name = item['name'] as String;
      final body = item['body'] as JsonRow;
      final id = body['balanceId'] as String;
      final changed = current.ids[name] != id ||
          (replace && (current.multiple.contains(name) ||
              current.onHand[name] != item['before'] ||
              current.held[name] != item['held']));
      if (!changed) continue;
      if (item['sent'] == true) {
        final ledger = await movements(id);
        if (ledger.any((r) => r is Map && r['balanceId'] == id &&
            r['operationKey'] == body['operationKey'] &&
            r['actorUserId'] == current.owner.user &&
            r['deltaOnHand'] == body['deltaOnHand'])) {
          continue;
        }
      }
      throw StateError('Saldo $name berubah. Rekonsiliasi dulu: ${body["operationKey"]}');
    }
  }

  Future<void> send({
    required Future<void> Function(String? raw) persist,
    required Future<JsonRow> Function(JsonRow body) post,
    required void Function(String name, int value) confirmed,
  }) async {
    if (_busy) throw StateError('Masih menyimpan.');
    _busy = true;
    try {
      while (lines.isNotEmpty) {
        final item = lines.first;
        final alreadySent = item['sent'] == true;
        item['sent'] = true;
        await persist(encode());
        final body = item['body'] as JsonRow;
        final JsonRow response;
        try {
          response = await post(Map<String, dynamic>.of(body));
        } on ApiException catch (e) {
          // Only release a fresh, explicitly rejected submission.
          // Never forget a previously ambiguous result on a later 4xx.
          if (!alreadySent && (const [400, 403, 404, 422].contains(e.statusCode) ||
              (e.statusCode == 409 && e.message == 'INVENTORY_INSUFFICIENT_STOCK'))) {
            final remaining = lines.map((e) => e['name']).join(', ');
            await persist(null);
            throw StateError('HTTP ${e.statusCode}: ${item["name"]} ditolak. '
                'Cek saldo. Belum tersimpan: $remaining.');
          }
          rethrow;
        }
        final data = response['data'];
        if (data is! Map || data['operationKey'] != body['operationKey'] ||
            data['balanceId'] != body['balanceId'] ||
            data['movementId'] is! String || data['replayed'] is! bool) {
          throw StateError('Konfirmasi tidak cocok. Gunakan Lanjutkan.');
        }
        final rest = lines.skip(1).toList();
        await persist(rest.isEmpty ? null : StockQueue(scope, replace, rest).encode());
        lines.removeAt(0);
        confirmed(item['name'] as String, item['value'] as int);
      }
    } finally {
      _busy = false;
    }
  }
}

class StockJournal {
  StockJournal(String base, StockScope owner)
      : key = 'checker.stock.v1.${base64Url.encode(utf8.encode(jsonEncode([base, owner.user])))}';

  final String key;
  static bool busy = false;
  static const _store = FlutterSecureStorage();

  Future<String?> read() => _store.read(key: key);

  Future<void> write(String? value) async {
    if (value == null) {
      await _store.delete(key: key);
    } else {
      await _store.write(key: key, value: value);
    }
    if (await read() != value) throw StateError('Penyimpanan lokal gagal.');
  }
}
