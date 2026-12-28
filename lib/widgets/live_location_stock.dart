import 'package:flutter/material.dart';

import '../core/services/api_client.dart';
import '../core/services/session_storage.dart';

/// Real stock by the authenticated staff member's assigned location.
/// Read-only: does not mutate stock or replace demo sales counters.
class LiveLocationStock extends StatefulWidget {
  const LiveLocationStock({super.key, required this.role});

  final String role;

  @override
  State<LiveLocationStock> createState() => _LiveLocationStockState();
}

class _LiveLocationStockState extends State<LiveLocationStock> {
  final ApiClient _api = ApiClient();

  bool _loading = true;
  String? _error;
  String? _location;
  List<_StockRow> _rows = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final token = await SessionStorage().readValidToken();

      if (token == null) {
        throw StateError('Session tidak ditemukan');
      }

      final assignments = await _api.get(
        '/inventory/my-assignments',
        token: token,
      );

      final payload = assignments['data'];

      if (payload is! Map<String, dynamic>) {
        throw const FormatException('Invalid assignment payload');
      }

      final isRider = widget.role == 'RIDER';

      final selected =
          payload[isRider ? 'riderAssignments' : 'warehouseAssignments'];

      if (selected is! List) {
        throw const FormatException('Invalid assignments list');
      }

      // Never choose a random cart/warehouse when ambiguous.
      if (selected.length != 1) {
        throw StateError(
          'Diperlukan tepat satu assignment aktif '
          '(ditemukan ${selected.length})',
        );
      }

      final assignment = selected.single;

      if (assignment is! Map) {
        throw const FormatException('Invalid assignment');
      }

      final locationObject = assignment[isRider ? 'pushcart' : 'warehouse'];

      if (locationObject is! Map ||
          locationObject['code'] is! String ||
          locationObject['inventoryLocation'] is! Map) {
        throw const FormatException('Invalid location assignment');
      }

      final code = locationObject['code'] as String;
      final location = locationObject['inventoryLocation'] as Map;
      final locationId = location['id'];

      if (locationId is! String || locationId.isEmpty) {
        throw const FormatException('Missing location ID');
      }

      final response = await _api.get(
        '/inventory/balances?locationId=$locationId&limit=200',
        token: token,
      );

      final data = response['data'];

      if (data is! List) {
        throw const FormatException('Invalid stock response');
      }

      final totals = <String, _StockRow>{};

      for (final raw in data) {
        if (raw is! Map ||
            raw['locationId'] != locationId ||
            raw['batch'] is! Map) {
          throw const FormatException('Invalid stock row');
        }

        final batch = raw['batch'] as Map;

        if (batch['product'] is! Map) {
          throw const FormatException('Missing product');
        }

        final product = batch['product'] as Map;
        final name = product['name'];
        final sku = product['sku'];
        final onHand = raw['quantityOnHand'];
        final held = raw['quantityHeld'];
        final bucket = raw['bucket'];

        if (name is! String ||
            sku is! String ||
            onHand is! int ||
            held is! int ||
            bucket is! String) {
          throw const FormatException('Invalid product stock');
        }

        // Only AVAILABLE stock is treated as usable.
        if (bucket != 'AVAILABLE') continue;

        final old = totals[sku];

        totals[sku] = _StockRow(
          name,
          (old?.onHand ?? 0) + onHand,
          (old?.held ?? 0) + held,
        );
      }

      if (!mounted) return;

      setState(() {
        _location = code;
        _rows = totals.values.toList()
          ..sort((a, b) => a.name.compareTo(b.name));
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _location = null;
        _rows = [];
        _error = 'Gagal memuat stok: $e';
      });
    }
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _rows.fold<int>(
      0,
      (sum, row) => sum + row.onHand,
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8DECB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Stok Aktual (Database)',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                onPressed: _loading ? null : _refresh,
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh stok',
              ),
            ],
          ),
          if (_loading)
            const LinearProgressIndicator()
          else if (_error != null)
            Text(
              _error!,
              style: const TextStyle(color: Colors.red),
            )
          else ...[
            Text(
              '${widget.role == 'RIDER' ? 'Gerobak' : 'Gudang'}: '
              '${_location ?? '-'}',
            ),
            const SizedBox(height: 6),
            if (_rows.isEmpty)
              const Text(
                'Belum ada baris saldo untuk lokasi ini.',
              )
            else ...[
              for (final row in _rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text(row.name)),
                      Text(
                        '${row.onHand} cup',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (row.held > 0) Text(' (${row.held} ditahan)'),
                    ],
                  ),
                ),
              const Divider(),
              Text(
                'Total fisik: $total cup',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
            const SizedBox(height: 8),
            const Text(
              'Read-only · stok AVAILABLE dari API. '
              'Angka transaksi pada bagian lain masih DEMO.',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF6B7280),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StockRow {
  const _StockRow(this.name, this.onHand, this.held);

  final String name;
  final int onHand;
  final int held;
}
