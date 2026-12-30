import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/api_client.dart';
import '../../core/services/session_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../models/rider_state.dart';
import '../../widgets/city_map.dart';
import '../../widgets/sheets.dart';
import 'rider_widgets.dart';

/// Permintaan Stok: Refill stock (hari ini) atau Pesan stock besok.
class StockRequestScreen extends StatefulWidget {
  const StockRequestScreen({super.key});

  @override
  State<StockRequestScreen> createState() => _StockRequestScreenState();
}

typedef _OrderScope = ({
  String userId,
  String assignmentId,
  String cartId,
  String locationId,
});

class _StockRequestScreenState extends State<StockRequestScreen> {
  _OrderScope? _draftScope;
  _OrderScope? _initialOrderScope;

  Future<_OrderScope> _readOrderScope(ApiClient api, String token) async {
    final me = (await api.get('/auth/me', token: token))['data'];
    if (me is! Map || me['roles'] is! List ||
        !(me['roles'] as List).contains('RIDER')) {
      throw StateError('Sesi Rider tidak tersedia.');
    }
    final result = await api.get('/inventory/my-assignments', token: token);
    final data = result['data'];
    final rows = data is Map ? data['riderAssignments'] : null;
    if (rows is! List || rows.length != 1 || rows.single is! Map) {
      throw StateError('Perlu satu penugasan gerobak aktif.');
    }
    final row = rows.single as Map;
    final cart = row['pushcart'];
    final location = cart is Map ? cart['inventoryLocation'] : null;
    String requireId(Object? value) {
      if (value is! String || value.trim().isEmpty) {
        throw StateError('Data penugasan gerobak tidak lengkap.');
      }
      return value;
    }

    return (
      userId: requireId(me['userId']),
      assignmentId: requireId(row['id']),
      cartId: requireId(cart is Map ? cart['id'] : null),
      locationId: requireId(location is Map ? location['id'] : null),
    );
  }

  Future<void> _verifyOrderScope(String token) async {
    final expected = _draftScope;
    final version = _cartVersion;
    if (expected == null || expected != _initialOrderScope) {
      throw StateError(
        'Penugasan belum terkonfirmasi. Buka ulang form sebelum mengirim.',
      );
    }
    final api = ApiClient();
    try {
      final active = await _readOrderScope(api, token);
      final current = await SessionStorage().readValidToken();
      if (!mounted || _mode == 0 || version != _cartVersion ||
          current != token || active != expected || _draftScope != expected) {
        throw StateError('Sesi atau penugasan berubah. Buka ulang form.');
      }
    } finally {
      api.close();
    }
  }
  int _mode = 0; // 0 pilih, 1 refill hari ini, 2 pesan besok
  late Map<String, int> _qty;
  bool _sent = false;
  bool _submitting = false;
  String _deliveryPoint = '';
  int _slideKey = 0;
  Map<String, dynamic>? _activeRefill;

  @override
  void initState() {
    super.initState();
    _loadActiveRefill();
  }

  Future<void> _loadActiveRefill() async {
    try {
      final token = await SessionStorage().readValidToken();
      if (token == null) return;
      final res = await ApiClient().get('/inventory/refill-requests', token: token);
      final data = res['data'];
      if (data is! List) return;
      Map<String, dynamic>? found;
      for (final row in data) {
        if (row is Map && row['kind'] == 'REFILL') {
          final st = (row['status'] ?? '').toString();
          if (st == 'APPROVED' || st == 'DISPATCHED' || st == 'PENDING' || st == 'RECEIVED') {
            found = Map<String, dynamic>.from(row);
            break;
          }
        }
      }
      if (mounted) setState(() => _activeRefill = found);
    } catch (_) {}
  }

  Map<String, int> _itemsToQty(dynamic raw) {
    final out = <String, int>{};
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          final name = (e['productName'] ?? '').toString();
          final q = int.tryParse((e['quantity'] ?? '0').toString()) ?? 0;
          if (name.isNotEmpty && q > 0) out[name] = q;
        }
      }
    }
    return out;
  }

  void _openRefillTrack(Map<String, dynamic> row) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RefillTrackScreen(
          requestId: row['id'].toString(),
          qty: _itemsToQty(row['items']),
          initialStatus: (row['status'] ?? 'PENDING').toString(),
          initialCart: (row['pushcartCode'] ?? RiderState.instance.cart).toString(),
          initialLocation: (row['location'] ?? 'Lokasi belum tercatat').toString(),
        ),
      ),
    ).then((_) => _afterRefillTrack());
  }

  Map<String, int>? _cartAvailable;
  bool _cartLoading = false;
  int _cartVersion = 0;

  String _remainingLabel(String product) {
    if (_cartLoading) return 'Memuat stok...';
    final stock = _cartAvailable;
    if (stock == null) return 'Stok tidak tersedia';
    final qty = stock[product.trim().toLowerCase()];
    return qty == null ? 'Belum ada saldo' : 'Tersisa $qty';
  }

  Future<void> _reloadCartStock() async {
    if (!mounted || _mode == 0) return;
    final version = ++_cartVersion;
    _draftScope = null;
    setState(() {
      _cartAvailable = null;
      _cartLoading = true;
    });

    final api = ApiClient();
    final session = SessionStorage();
    try {
      final token = await session.readValidToken();
      if (token == null) throw StateError('Sesi Rider habis.');

      final scope = await _readOrderScope(api, token);
      final liveToken = await session.readValidToken();
      if (!mounted || version != _cartVersion || _mode == 0) return;
      if (liveToken != token) throw StateError('Sesi Rider berubah.');
      final initial = _initialOrderScope;
      if (initial != null && initial != scope) {
        throw StateError(
          'Penugasan berubah. Kembali dan buka form baru untuk gerobak aktif.',
        );
      }
      _initialOrderScope ??= scope;
      _draftScope = scope;
      final id = scope.locationId;
      final response = await api.get(
        '/inventory/balances?locationId=${Uri.encodeQueryComponent(id)}&limit=200',
        token: token,
      );
      final rows = response['data'];
      if (rows is! List || rows.length >= 200) {
        throw StateError('Daftar saldo tidak lengkap.');
      }

      final totals = <String, int>{};
      final products = <String, String>{};
      final seen = <String>{};
      final now = DateTime.now().toUtc();

      for (final row in rows) {
        if (row is! Map || row['locationId'] != id || row['bucket'] is! String) {
          throw StateError('Lokasi saldo tidak sesuai gerobak.');
        }
        if (row['bucket'] != 'AVAILABLE') continue;

        final batch = row['batch'];
        final product = batch is Map ? batch['product'] : null;
        if (batch is! Map || product is! Map) {
          throw const FormatException('Data batch tidak lengkap.');
        }

        final expiry = batch['expiresAt'];
        if (expiry != null) {
          final date = DateTime.tryParse(expiry.toString());
          if (date == null) throw const FormatException('Tanggal batch invalid.');
          if (date.toUtc().isBefore(now)) continue;
        }

        final balanceId = row['id'];
        final productId = product['id'];
        final name = product['name'];
        final physical = row['quantityOnHand'];
        final held = row['quantityHeld'];
        if (balanceId is! String || balanceId.isEmpty || !seen.add(balanceId) ||
            productId is! String || productId.isEmpty ||
            name is! String || name.trim().isEmpty ||
            physical is! int || held is! int || held < 0 || physical < held) {
          throw StateError('Saldo gerobak tidak valid.');
        }

        final key = name.trim().toLowerCase();
        if (products.putIfAbsent(key, () => productId) != productId) {
          throw StateError('Nama produk ganda. Periksa katalog.');
        }
        totals[key] = (totals[key] ?? 0) + physical - held;
      }

      final current = await session.readValidToken();
      if (!mounted || version != _cartVersion) return;
      if (current != token) throw StateError('Sesi Rider berubah.');
      setState(() => _cartAvailable = totals);
    } catch (error) {
      if (!mounted || version != _cartVersion || _mode == 0) return;
      final message = error is StateError
          ? error.message
          : 'Gagal muat stok. Buka ulang form untuk mencoba lagi.';
      snack(context, message);
    } finally {
      api.close();
      if (mounted && version == _cartVersion) {
        setState(() => _cartLoading = false);
      }
    }
  }

  void _afterRefillTrack() {
    if (!mounted) return;
    unawaited(_loadActiveRefill());
    if (_mode != 0) unawaited(_reloadCartStock());
  }

  bool _copying = false;

  Future<void> _copyYesterday() async {
    if (_mode != 2 || _copying || _submitting || _sent) return;
    final draft = _qty;
    final copyVersion = _cartVersion;
    final before = Map<String, int>.of(draft);
    final api = ApiClient();
    final session = SessionStorage();
    setState(() => _copying = true);

    try {
      final token = await session.readValidToken();
      if (token == null) throw StateError('Sesi Rider habis. Login ulang.');

      final me = (await api.get('/auth/me', token: token))['data'];
      final userId = me is Map ? me['userId'] : null;
      if (userId is! String || userId.isEmpty ||
          me is! Map || me['roles'] is! List ||
          !(me['roles'] as List).contains('RIDER')) {
        throw StateError('Akun Rider tidak valid.');
      }

      final scope = (await api.get(
        '/inventory/my-assignments', token: token,
      ))['data'];
      final rows = scope is Map ? scope['riderAssignments'] : null;
      if (rows is! List || rows.length != 1 || rows.single is! Map) {
        throw StateError('Perlu tepat satu gerobak aktif.');
      }
      final cart = rows.single['pushcart'];
      final cartId = cart is Map ? cart['id'] : null;
      final expected = _draftScope;
      if (expected == null || expected.userId != userId ||
          expected.assignmentId != rows.single['id'] ||
          expected.cartId != cartId) {
        throw StateError('Penugasan berbeda. Buka ulang form sebelum menyalin.');
      }
      if (cartId is! String || cartId.isEmpty) {
        throw StateError('Gerobak Rider belum tersedia.');
      }

      final response = await api.get(
        '/inventory/refill-requests?kind=TOMORROW',
        token: token,
      );
      final history = response['data'];
      if (history is! List) {
        throw const FormatException('Riwayat tidak valid.');
      }

      const wib = Duration(hours: 7);
      final yesterday = DateTime.now().toUtc().add(wib)
          .subtract(const Duration(days: 1));
      Map? chosen;
      DateTime? latest;
      for (final row in history) {
        if (row is! Map || row['kind'] != 'TOMORROW' ||
            row['riderUserId'] != userId || row['pushcartId'] != cartId ||
            row['status'] == 'REJECTED') {
          continue;
        }
        final created = DateTime.tryParse(row['createdAt'].toString());
        if (created == null || !created.isUtc) {
          throw StateError('Waktu pesanan tidak valid. Isian tidak diubah.');
        }
        if (!DateUtils.isSameDay(created.add(wib), yesterday)) continue;
        if (latest == null || created.isAfter(latest)) {
          latest = created;
          chosen = row;
        }
      }

      if (chosen == null) {
        throw StateError(history.length >= 100
            ? 'Pesanan kemarin tidak ditemukan di 100 data terbaru.'
            : 'Tidak ada pesanan kemarin untuk akun dan gerobak ini.');
      }

      final items = chosen['items'];
      if (items is! List || items.isEmpty) {
        throw StateError('Pesanan kemarin tidak punya rincian.');
      }
      final names = <String, String>{
        for (final m in riderMenu) m.name.trim().toLowerCase(): m.name,
      };
      if (names.length != riderMenu.length) {
        throw StateError('Nama menu ganda. Isian tidak diubah.');
      }
      final next = {for (final m in riderMenu) m.name: 0};
      final seen = <String>{};
      for (final item in items) {
        if (item is! Map) throw const FormatException('Item tidak valid.');
        final raw = item['productName'];
        final name = raw is String ? names[raw.trim().toLowerCase()] : null;
        final qty = item['quantity'];
        if (name == null || !seen.add(name) || qty is! int || qty <= 0) {
          throw StateError('Menu atau jumlah tidak cocok. Isian tidak diubah.');
        }
        next[name] = qty;
      }

      final current = await session.readValidToken();
      if (!mounted || _mode != 2 || !identical(_qty, draft)) return;
      if (current != token) throw StateError('Sesi berubah. Buka ulang form.');
      if (before.keys.any((name) => before[name] != _qty[name])) {
        snack(context, 'Jumlah sudah lo edit. Isian manual dipertahankan.');
        return;
      }
      if (!mounted || _mode != 2 || !identical(_qty, draft)) return;
      if (_cartVersion != copyVersion || _draftScope == null ||
          _draftScope != _initialOrderScope) {
        throw StateError(
          'Stok atau penugasan berubah. Pesanan tidak disalin.',
        );
      }
      setState(() => _qty = next);
      snack(context, 'Pesanan kemarin disalin. Cek jumlah sebelum kirim.');
    } catch (e) {
      if (!mounted || _mode != 2 || !identical(_qty, draft)) return;
      snack(context, e is StateError
          ? e.message : 'Riwayat gagal dimuat. Isian tidak diubah.');
    } finally {
      api.close();
      if (mounted && identical(_qty, draft)) {
        setState(() => _copying = false);
      }
    }
  }

  void _start(int mode) {
    if (mode == 1 && _activeRefill != null) {
      _openRefillTrack(_activeRefill!);
      return;
    }
    setState(() {
      _mode = mode;
      _initialOrderScope = null;
      _draftScope = null;
      _deliveryPoint = '';
      _copying = false;
      _sent = false;
      _qty = {for (final m in riderMenu) m.name: mode == 1 ? 3 : 0};
    });
    unawaited(_reloadCartStock());
  }

  int get _total => riderMenu.fold(0, (a, m) => a + m.price * _qty[m.name]!);

  String _mode0Banner() {
    if (_activeRefill == null) return 'Pilih refill hari ini atau pesan stok besok';
    final st = (_activeRefill!['status'] ?? '').toString();
    if (st == 'DISPATCHED') {
      return 'Refill sedang dikirim — ketuk Refill stock untuk terima';
    }
    if (st == 'RECEIVED') {
      return 'Refill sudah diterima — menunggu Checker selesai';
    }
    return 'Refill menunggu persetujuan Checker';
  }

  Future<void> _submitRequest() async {
    if (_submitting || _copying || _sent) return;
    if (_total == 0) {
      snack(context, 'Isi jumlah dulu ya');
      setState(() => _slideKey++);
      return;
    }
    final point = _deliveryPoint.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (point.isEmpty || point.length > 200) {
      snack(context, 'Isi titik antar dulu, maksimal 200 karakter.');
      setState(() => _slideKey++);
      return;
    }
    FocusScope.of(context).unfocus();
    final items = <Map<String, dynamic>>[];
    for (final m in riderMenu) {
      final q = _qty[m.name] ?? 0;
      if (q > 0) {
        items.add({'productName': m.name, 'quantity': q});
      }
    }
    setState(() => _submitting = true);
    try {
      final token = await SessionStorage().readValidToken();
      if (token == null) throw StateError('Sesi Rider tidak tersedia');
      final orderScope = _initialOrderScope;
      final sendVersion = _cartVersion;
      final sendMode = _mode;
      await _verifyOrderScope(token);
      if (!mounted) return;
      if (orderScope == null || orderScope != _draftScope ||
          orderScope != _initialOrderScope || sendVersion != _cartVersion ||
          sendMode != _mode) {
        throw StateError('Form berubah. Buka ulang sebelum mengirim.');
      }
      final res = await ApiClient().post(
        '/inventory/refill-requests',
        body: {
          'expectedAssignmentId': orderScope.assignmentId,
          'expectedCartId': orderScope.cartId,
          'expectedLocationId': orderScope.locationId,
          'kind': _mode == 1 ? 'REFILL' : 'TOMORROW',
          'items': items,
          'location': point,
        },
        token: token,
      );
      if (!mounted) return;
      final created = res['data'];
      setState(() {
        _sent = true;
        _submitting = false;
        if (_mode == 1 && created is Map) {
          _activeRefill = Map<String, dynamic>.from(created);
        }
      });
      if (_mode == 1 && created is Map) {
        final reqId = created['id'].toString();
        final sentQty = Map<String, int>.of(_qty);
        showRiderSuccess(
          context,
          'Pesanan Refill Terkirim!',
          button: 'Lihat posisi',
          onButton: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RefillTrackScreen(
                  requestId: reqId,
                  qty: sentQty,
                  initialStatus: 'PENDING',
                  initialCart: (created['pushcartCode'] ?? RiderState.instance.cart).toString(),
                  initialLocation: (created['location'] ?? point).toString(),
                ),
              ),
            ).then((_) => _afterRefillTrack());
          },
        );
      } else {
        showRiderSuccess(context, 'Pesanan Terkirim', onButton: () {
          Navigator.pop(context);
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _slideKey++;
      });
      if (e is ApiException && e.statusCode == 409 &&
          e.message == 'RIDER_ASSIGNMENT_CHANGED') {
        snack(context, 'Penugasan berubah. Pesanan tidak disimpan. Buka ulang form.');
        return;
      }
      snack(context, 'Gagal kirim permintaan: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return RiderScaffold(
      navIndex: 0,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GestureDetector(
              onTap: _submitting ? null : () => _mode == 0 || _sent
                  ? Navigator.pop(context)
                  : setState(() => _mode = 0),
              child: const Icon(Icons.arrow_back, color: riderDark)),
          const SizedBox(width: 8),
          const Text('Permintaan Stok',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 12),
        if (_mode == 0) ...[
          RiderCard(
              color: const Color(0xFFE7E1D4),
              child: Text(_mode0Banner(),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800))),
          const SizedBox(height: 12),
          RiderSoftButton('Refill stock', onTap: () => _start(1)),
          const SizedBox(height: 10),
          RiderSoftButton('Pesan stock besok', onTap: () => _start(2)),
        ] else ...[
          RiderCard(
              color: const Color(0xFFE7E1D4),
              child: Text(
                  _mode == 1
                      ? 'Berlaku : Refill stock hari ini'
                      : 'Pesanan stok untuk besok',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800))),
          const SizedBox(height: 10),
          TextField(
            key: ValueKey('delivery-point-$_mode'),
            enabled: !_submitting && !_sent,
            maxLength: 200,
            maxLines: 2,
            minLines: 1,
            keyboardType: TextInputType.streetAddress,
            textInputAction: TextInputAction.done,
            onChanged: (value) => _deliveryPoint = value,
            decoration: InputDecoration(
              labelText: 'Titik antar',
              hintText: 'Contoh: Lobi gedung B, dekat pintu barat',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          for (final m in riderMenu)
            MenuQtyRow(
                menu: m,
                sub: _remainingLabel(m.name),
                qty: _qty[m.name]!,
                onChanged: (v) { if (!_submitting && !_sent) { setState(() => _qty[m.name] = v); } }),
          Row(children: [
            const Expanded(
                child: Text('Total',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
            Text(fmt(_total),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          if (_mode == 2) ...[
            RiderSoftButton(
              _copying ? 'Memuat pesanan...' : 'Salin pesanan kemarin',
              icon: Icons.history,
              onTap: _copyYesterday,
            ),
            const SizedBox(height: 10),
          ],
          SlideAction(
            _submitting ? 'Mengirim...' : 'Geser untuk kirim',
            key: ValueKey('req-slide-$_mode-$_slideKey'),
            onDone: _submitRequest,
          ),
        ],
      ]),
    );
  }
}

/// Posisi pengantar refill + slider "Refill Diterima" tersambung ke DB.
class RefillTrackScreen extends StatefulWidget {
  const RefillTrackScreen({
    super.key,
    required this.qty,
    this.requestId,
    this.initialStatus = 'PENDING',
    this.initialCart,
    this.initialLocation = 'Lokasi belum tercatat',
  });

  final Map<String, int> qty;
  final String? requestId;
  final String initialStatus;
  final String? initialCart;
  final String initialLocation;

  @override
  State<RefillTrackScreen> createState() => _RefillTrackScreenState();
}

class _RefillTrackScreenState extends State<RefillTrackScreen> {
  late String _status = widget.initialStatus;
  late Map<String, int> _qty = Map<String, int>.of(widget.qty);
  String? _refCode;
  String? _rejectReason;
  bool _receiving = false;
  int _slideKey = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.requestId != null) {
      _poll();
      _timer = Timer.periodic(const Duration(seconds: 4), (_) => _poll());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _trackApi.close();
    super.dispose();
  }

  final ApiClient _trackApi = ApiClient();
  bool _polling = false;
  int _revision = 0;

  bool get _finished => _status == 'COMPLETED' || _status == 'REJECTED';

  void _applyRow(Map row) {
    if (!mounted || row['id'] != widget.requestId || row['kind'] != 'REFILL') {
      return;
    }
    final next = row['status'];
    if (next is! String ||
        !const ['PENDING', 'APPROVED', 'DISPATCHED', 'RECEIVED', 'COMPLETED', 'REJECTED']
            .contains(next)) {
      return;
    }
    if (_finished ||
        (_status == 'RECEIVED' && next != 'COMPLETED') ||
        (_status == 'DISPATCHED' && next == 'PENDING')) {
      return;
    }
    final qty = <String, int>{};
    final items = row['items'];
    if (items is List) {
      for (final item in items) {
        if (item is! Map) continue;
        final name = item['productName'];
        final count = item['quantity'];
        if (name is String && name.isNotEmpty && count is int && count > 0) {
          qty[name] = (qty[name] ?? 0) + count;
        }
      }
    }
    setState(() {
      _status = next;
      _refCode = row['referenceCode']?.toString() ?? _refCode;
      _rejectReason = row['rejectReason']?.toString();
      if (qty.isNotEmpty) _qty = qty;
    });
    if (_finished) _timer?.cancel();
  }

  Future<void> _poll() async {
    if (!mounted || _polling || _receiving || _finished ||
        widget.requestId == null) {
      return;
    }
    _polling = true;
    final revision = _revision;
    try {
      final token = await SessionStorage().readValidToken();
      if (token == null || !mounted || revision != _revision) return;
      final res = await _trackApi.get(
        '/inventory/refill-requests?kind=REFILL',
        token: token,
      );
      if (!mounted || revision != _revision || _receiving) return;
      final rows = res['data'];
      if (rows is! List) return;
      for (final row in rows) {
        if (row is Map && row['id'] == widget.requestId) {
          _applyRow(row);
          return;
        }
      }
    } catch (_) {
      // Keep the last known state. A failed GET never confirms receipt.
    } finally {
      _polling = false;
    }
  }

  String _statusLabel() {
    switch (_status) {
      case 'CHECKING':
        return 'Mengecek penerimaan. Jangan kirim ulang dulu.';
      case 'PENDING':
        return 'Menunggu persetujuan Checker...';
      case 'APPROVED':
        return 'Disetujui Checker. Transfer sedang diproses.';
      case 'DISPATCHED':
        return _refCode != null
            ? 'Sedang diantar ($_refCode) — geser jika diterima!'
            : 'Sedang diantar — geser jika diterima!';
      case 'RECEIVED':
        return 'Sudah diterima! Menunggu Checker menyelesaikan.';
      case 'COMPLETED':
        return 'Refill selesai — stok sudah masuk gerobak!';
      case 'REJECTED':
        return _rejectReason != null && _rejectReason!.isNotEmpty
            ? 'Ditolak Checker: $_rejectReason'
            : 'Refill ditolak Checker.';
      default:
        return 'Status: $_status';
    }
  }

  Future<void> _confirmReceive() async {
    if (_receiving) return;
    final id = widget.requestId;
    if (id == null || id.trim().isEmpty) {
      snack(context, 'ID refill tidak tersedia. Buka ulang permintaan.');
      setState(() => _slideKey++);
      return;
    }
    if (_status != 'DISPATCHED') {
      snack(context, _statusLabel());
      setState(() => _slideKey++);
      return;
    }

    _revision++;
    setState(() => _receiving = true);
    var submitted = false;
    try {
      final token = await SessionStorage().readValidToken();
      if (!mounted) return;
      if (token == null) {
        snack(context, 'Sesi Rider habis. Login ulang.');
        return;
      }
      submitted = true;
      final res = await _trackApi.post(
        '/inventory/refill-requests/$id/receive',
        body: {},
        token: token,
      );
      if (!mounted) return;
      final row = res['data'];
      if (row is! Map || row['id'] != id || row['kind'] != 'REFILL' ||
          (row['status'] != 'RECEIVED' && row['status'] != 'COMPLETED')) {
        throw const FormatException('Konfirmasi refill tidak cocok');
      }
      _applyRow(row);
      snack(context, _statusLabel());
    } catch (_) {
      if (!mounted) return;
      if (submitted) {
        setState(() => _status = 'CHECKING');
        snack(context, 'Konfirmasi belum pasti. Mengecek status ke server.');
      } else {
        snack(context, 'Sesi tidak bisa dibaca. Coba login ulang.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _receiving = false;
          _slideKey++;
        });
        if (_status == 'CHECKING') unawaited(_poll());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = RiderState.instance;
    final cartLabel = widget.initialCart ?? s.cart;
    return RiderScaffold(
      navIndex: 0,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GestureDetector(
              onTap: () => Navigator.pop(context),
              child: const Icon(Icons.arrow_back, color: riderDark)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('Refill',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          if (widget.requestId != null)
            IconButton(
              icon: const Icon(Icons.refresh, color: riderDark, size: 20),
              onPressed: _poll,
            ),
        ]),
        const SizedBox(height: 12),
        RiderCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 150,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(fit: StackFit.expand, children: [
                  CustomPaint(painter: CityMapPainter()),
                  const Positioned(
                      left: 20, top: 14, child: Icon(Icons.circle, color: AppColors.green, size: 16)),
                  Positioned(right: 30, bottom: 20, child: RiderMarker(cartLabel)),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            Text(_statusLabel(),
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _status == 'REJECTED'
                        ? const Color(0xFFC0392B)
                        : _status == 'COMPLETED' || _status == 'RECEIVED'
                            ? AppColors.green
                            : AppColors.amberDark)),
            Text('${s.name} ($cartLabel)',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            for (final e in _qty.entries)
              Text('${e.value} ${e.key}', style: const TextStyle(fontSize: 12)),
            const Divider(height: 22),
            const Text('Titik Antar',
                style: TextStyle(fontWeight: FontWeight.w800)),
            Text(widget.initialLocation,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            SlideAction(
              _receiving
                  ? 'Mengonfirmasi...'
                  : _status == 'DISPATCHED'
                      ? 'Geser untuk refill diterima'
                      : _status == 'PENDING'
                          ? 'Menunggu Checker setujui'
                          : 'Status: $_status',
              key: ValueKey('track-slide-$_status-$_slideKey'),
              onDone: _confirmReceive,
            ),
          ]),
        ),
      ]),
    );
  }
}
