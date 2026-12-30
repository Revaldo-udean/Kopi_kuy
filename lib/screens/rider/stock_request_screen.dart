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

class _StockRequestScreenState extends State<StockRequestScreen> {
  int _mode = 0; // 0 pilih, 1 refill hari ini, 2 pesan besok
  late Map<String, int> _qty;
  bool _sent = false;
  bool _submitting = false;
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
          if (st == 'DISPATCHED' || st == 'PENDING' || st == 'RECEIVED') {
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
          initialLocation: (row['location'] ?? 'Taman Suropati').toString(),
        ),
      ),
    ).then((_) => _loadActiveRefill());
  }

  void _start(int mode) {
    if (mode == 1 && _activeRefill != null) {
      _openRefillTrack(_activeRefill!);
      return;
    }
    setState(() {
      _mode = mode;
      _sent = false;
      _qty = {for (final m in riderMenu) m.name: mode == 1 ? 3 : 15};
    });
  }

  int get _total => riderMenu.fold(0, (a, m) => a + m.price * _qty[m.name]!);

  String _mode0Banner() {
    if (_activeRefill == null) return 'Berlaku : Senin 02 Oktober 2026';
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
    if (_submitting) return;
    if (_total == 0) {
      snack(context, 'Isi jumlah dulu ya');
      setState(() => _slideKey++);
      return;
    }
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
      final res = await ApiClient().post(
        '/inventory/refill-requests',
        body: {
          'kind': _mode == 1 ? 'REFILL' : 'TOMORROW',
          'items': items,
          'location': 'Taman Suropati',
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
                  initialLocation: (created['location'] ?? 'Taman Suropati').toString(),
                ),
              ),
            ).then((_) => _loadActiveRefill());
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
              onTap: () => _mode == 0 || _sent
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
                      : 'Berlaku : Senin 02 Oktober 2026',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800))),
          const SizedBox(height: 10),
          for (final m in riderMenu)
            MenuQtyRow(
                menu: m,
                sub: 'Tersisa ${RiderState.instance.sisa(m.name)}',
                qty: _qty[m.name]!,
                onChanged: (v) => setState(() => _qty[m.name] = v)),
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
            RiderSoftButton('Salin pesanan kemarin', icon: Icons.history,
                onTap: () {
              setState(() {
                for (final m in riderMenu) {
                  _qty[m.name] = 15;
                }
              });
              snack(context, 'Pesanan kemarin disalin');
            }),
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
    this.initialLocation = 'Taman Suropati',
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
        !const ['PENDING', 'DISPATCHED', 'RECEIVED', 'COMPLETED', 'REJECTED']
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
