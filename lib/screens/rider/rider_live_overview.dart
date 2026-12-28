import 'package:flutter/material.dart';

import '../../core/services/api_client.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/session_storage.dart';
import '../../models/rider_state.dart';
import 'rider_widgets.dart';

/// Tampilan baca-saja dari API development. Tidak menyimpulkan gerobak milik rider.
class RiderLiveOverview extends StatefulWidget {
  const RiderLiveOverview({super.key});

  @override
  State<RiderLiveOverview> createState() => _RiderLiveOverviewState();
}

class _RiderLiveOverviewState extends State<RiderLiveOverview> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  String? _error;
  String? _email;
  int? _products;
  int? _pushcarts;
  int? _balances;
  String? _assignedCart;
  String? _assignmentNote;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  int _count(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! List) {
      throw const FormatException('Expected list in API response');
    }
    return data.length;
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

      final me = await AuthService(_api).me(token);
      if (!me.hasRole('RIDER')) {
        throw StateError('Sesi ini bukan Rider');
      }

      // Inventory endpoint mengembalikan data global, bukan assignment rider.
      final products = await _api.get('/inventory/products', token: token);
      final pushcarts = await _api.get('/inventory/pushcarts', token: token);
      final balances = await _api.get('/inventory/balances', token: token);
      final assignmentResponse =
          await _api.get('/inventory/my-assignments', token: token);
      final assignmentData = assignmentResponse['data'];
      if (assignmentData is! Map<String, dynamic> ||
          assignmentData['riderAssignments'] is! List) {
        throw const FormatException('Invalid rider assignment response');
      }
      final assignments = assignmentData['riderAssignments'] as List;
      String? assignedCode;
      String note = 'Belum ada gerobak aktif yang ditugaskan.';
      if (assignments.length == 1) {
        final item = assignments.single;
        if (item is! Map ||
            item['pushcart'] is! Map ||
            item['pushcart']['code'] is! String ||
            (item['pushcart']['code'] as String).trim().isEmpty) {
          throw const FormatException('Invalid pushcart assignment');
        }
        assignedCode = (item['pushcart']['code'] as String).trim();
        note = 'Gerobak aktif sesuai assignment akun Rider.';
      } else if (assignments.length > 1) {
        note =
            'Ada beberapa assignment aktif. Perlu pemilihan gerobak; tidak memilih otomatis.';
      }

      if (!mounted) return;
      RiderState.instance.update(() {
        final rider = RiderState.instance;
        rider.name = me.fullName.trim().isEmpty ? 'Rider' : me.fullName.trim();
        rider.cartFromBackend = assignedCode != null;
        rider.cart = assignedCode ?? '—';
      });
      setState(() {
        _email = me.email;
        _products = _count(products);
        _pushcarts = _count(pushcarts);
        _balances = _count(balances);
        _assignedCart = assignedCode;
        _assignmentNote = note;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? 'API ${error.statusCode}: ${error.message}'
            : 'Belum bisa memuat data backend: $error';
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RiderCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(
                child: Text('Data Backend (Read-only)',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: _loading ? null : _refresh,
                icon: const Icon(Icons.refresh),
              ),
            ]),
            if (_loading)
              const LinearProgressIndicator()
            else if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red))
            else ...[
              Text('Akun: ${_email ?? '-'}'),
              Text('Produk terdaftar: $_products'),
              Text('Gerobak terdaftar (semua): $_pushcarts'),
              Text('Baris saldo stok (semua): $_balances'),
              Text('Gerobak saya: ${_assignedCart ?? 'Belum ditetapkan'}'),
              Text(_assignmentNote ?? '', style: const TextStyle(fontSize: 11)),
              const SizedBox(height: 4),
              const Text(
                'Angka penjualan di bawah masih DEMO, bukan laporan database.',
                style: TextStyle(fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
