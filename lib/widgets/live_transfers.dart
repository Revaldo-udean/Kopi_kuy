import 'package:flutter/material.dart';

import '../core/services/api_client.dart';
import '../core/services/session_storage.dart';

/// Read-only transfers scoped by backend active assignments.
class LiveTransfers extends StatefulWidget {
  const LiveTransfers({super.key, required this.role});

  final String role;

  @override
  State<LiveTransfers> createState() => _LiveTransfersState();
}

class _LiveTransfersState extends State<LiveTransfers> {
  final ApiClient _api = ApiClient();

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _transfers = [];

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
        throw StateError('Sesi staf tidak tersedia');
      }

      final response = await _api.get(
        '/inventory/transfers',
        token: token,
      );

      final data = response['data'];
      if (data is! List) {
        throw const FormatException('Invalid transfer response');
      }

      final transfers = data.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid transfer item');
        }
        return item;
      }).toList();

      if (!mounted) return;

      setState(() {
        _transfers = transfers;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = error is ApiException
            ? 'API ${error.statusCode}: ${error.message}'
            : 'Gagal membaca transfer: $error';
      });
    }
  }

  String _name(dynamic value) {
    if (value is Map && value['code'] != null) {
      return value['code'].toString();
    }
    return '—';
  }

  String _productName(dynamic item) {
    if (item is! Map) return 'Produk';

    final batch = item['batch'];
    if (batch is Map) {
      final product = batch['product'];
      if (product is Map) {
        return (product['name'] ?? product['sku'] ?? 'Produk').toString();
      }
    }
    return 'Produk';
  }

  Widget _transferCard(Map<String, dynamic> transfer) {
    final reference = (transfer['referenceCode'] ?? 'Transfer').toString();
    final status = (transfer['status'] ?? 'UNKNOWN').toString();

    final warehouse = _name(transfer['warehouse']);
    final pushcart = _name(transfer['pushcart']);

    final rawItems = transfer['items'];
    final items = rawItems is List ? rawItems : [];

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              reference,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text('Status: $status'),
            Text('$warehouse → $pushcart'),
            const SizedBox(height: 6),
            for (final item in items) Text('• ${_productName(item)}'),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Transfer Stok Aktual',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Muat ulang transfer',
                    onPressed: _loading ? null : _refresh,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              Text(
                '${widget.role} • PostgreSQL via API',
                style: const TextStyle(fontSize: 11),
              ),
              if (_loading)
                const LinearProgressIndicator()
              else if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                )
              else if (_transfers.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'Belum ada transfer pada penugasan aktif.',
                  ),
                )
              else ...[
                Text('${_transfers.length} transfer ditemukan'),
                for (final transfer in _transfers) _transferCard(transfer),
              ],
              const SizedBox(height: 6),
              const Text(
                'Read-only • Tidak mengubah saldo stok',
                style: TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
