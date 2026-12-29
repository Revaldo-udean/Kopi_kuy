import 'package:flutter/material.dart';

import '../core/services/api_client.dart';
import '../core/services/session_storage.dart';

/// Transfers list with role-scoped lifecycle actions.
class LiveTransfers extends StatefulWidget {
  const LiveTransfers({super.key, required this.role});

  final String role;

  @override
  State<LiveTransfers> createState() => _LiveTransfersState();
}

class _LiveTransfersState extends State<LiveTransfers> {
  final ApiClient _api = ApiClient();

  bool _loading = true;
  String? _busyTransferId;
  String? _error;
  List<Map<String, dynamic>> _transfers = [];

  bool get _isChecker => widget.role.toUpperCase() == 'CHECKER';
  bool get _isRider => widget.role.toUpperCase() == 'RIDER';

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

  String _opKey(String action, String id) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final shortId = id.length > 8 ? id.substring(0, 8) : id;
    return 'flutter-$action-$shortId-$ts';
  }

  int _defaultItemQty(Map<dynamic, dynamic> item) {
    final raw = item['verifiedQuantity'] ??
        item['receivedQuantity'] ??
        item['dispatchedQuantity'] ??
        item['preparedQuantity'] ??
        item['requestedQuantity'] ??
        item['quantity'] ??
        0;
    if (raw is int) return raw;
    return int.tryParse(raw.toString()) ?? 0;
  }

  Future<void> _runAction({
    required String transferId,
    required String label,
    required String path,
    required Map<String, dynamic> body,
  }) async {
    setState(() {
      _busyTransferId = transferId;
      _error = null;
    });

    try {
      final token = await SessionStorage().readValidToken();
      if (token == null) {
        throw StateError('Sesi staf tidak tersedia');
      }

      await _api.post(path, body: body, token: token);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label berhasil')),
      );
      await _refresh();
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? 'API ${error.statusCode}: ${error.message}'
          : 'Gagal $label: $error';
      setState(() {
        _error = message;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _busyTransferId = null;
        });
      }
    }
  }

  List<Map<String, dynamic>> _buildQuantityItems(List<dynamic> rawItems) {
    return rawItems.whereType().map((item) {
      return {
        'itemId': item['id'].toString(),
        'quantity': _defaultItemQty(item),
      };
    }).toList();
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
        final name = (product['name'] ?? product['sku'] ?? 'Produk').toString();
        final qty = _defaultItemQty(item);
        return qty > 0 ? '$name ($qty)' : name;
      }
    }
    return 'Produk';
  }

  Widget? _actionButton(Map<String, dynamic> transfer, List<dynamic> items) {
    final id = (transfer['id'] ?? '').toString();
    if (id.isEmpty) return null;

    final status = (transfer['status'] ?? '').toString().toUpperCase();
    final isBusy = _busyTransferId == id;

    if (_isChecker && status == 'PREPARED') {
      return ElevatedButton.icon(
        onPressed: _busyTransferId != null
            ? null
            : () => _runAction(
                  transferId: id,
                  label: 'Dispatch transfer',
                  path: '/inventory/transfers/$id/dispatch',
                  body: {'operationKey': _opKey('dispatch', id)},
                ),
        icon: isBusy
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.local_shipping, size: 16),
        label: const Text('Dispatch'),
      );
    }

    if (_isRider && (status == 'IN_TRANSIT' || status == 'DISPATCHED')) {
      return ElevatedButton.icon(
        onPressed: _busyTransferId != null
            ? null
            : () => _runAction(
                  transferId: id,
                  label: 'Receive transfer',
                  path: '/inventory/transfers/$id/receive',
                  body: {'items': _buildQuantityItems(items)},
                ),
        icon: isBusy
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.inventory_2, size: 16),
        label: const Text('Receive'),
      );
    }

    if (_isChecker && status == 'RECEIVED') {
      return ElevatedButton.icon(
        onPressed: _busyTransferId != null
            ? null
            : () => _runAction(
                  transferId: id,
                  label: 'Verify transfer',
                  path: '/inventory/transfers/$id/verify',
                  body: {'items': _buildQuantityItems(items)},
                ),
        icon: isBusy
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.verified, size: 16),
        label: const Text('Verify'),
      );
    }

    if (_isChecker && status == 'VERIFIED') {
      return ElevatedButton.icon(
        onPressed: _busyTransferId != null
            ? null
            : () => _runAction(
                  transferId: id,
                  label: 'Settle transfer',
                  path: '/inventory/transfers/$id/settle',
                  body: {'operationKey': _opKey('settle', id)},
                ),
        icon: isBusy
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.check_circle, size: 16),
        label: const Text('Settle'),
      );
    }

    return null;
  }

  Widget _transferCard(Map<String, dynamic> transfer) {
    final reference = (transfer['referenceCode'] ?? 'Transfer').toString();
    final status = (transfer['status'] ?? 'UNKNOWN').toString();

    final warehouse = _name(transfer['warehouse']);
    final pushcart = _name(transfer['pushcart']);

    final rawItems = transfer['items'];
    final items = rawItems is List ? rawItems : [];
    final action = _actionButton(transfer, items);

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
            if (action != null) ...[
              const SizedBox(height: 10),
              action,
            ],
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
                'Lifecycle aktif • Sesuai role Checker/Rider',
                style: TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
