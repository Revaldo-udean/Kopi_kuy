import 'package:flutter/material.dart';

import '../../core/services/api_client.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/session_storage.dart';
import '../../models/checker_state.dart';
import 'checker_widgets.dart';

/// Read-only warehouse assignment for the authenticated Checker.
/// This does not modify the demo stock counters or ledger.
class CheckerLiveAssignment extends StatefulWidget {
  const CheckerLiveAssignment({super.key});

  @override
  State<CheckerLiveAssignment> createState() => _CheckerLiveAssignmentState();
}

class _CheckerLiveAssignmentState extends State<CheckerLiveAssignment> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  String? _error;
  String? _warehouse;
  String? _email;
  String? _note;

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
      if (token == null) throw StateError('Sesi staf tidak tersedia');
      final me = await AuthService(_api).me(token);
      if (!me.hasRole('CHECKER')) throw StateError('Sesi bukan Checker');
      final payload = await _api.get('/inventory/my-assignments', token: token);
      final data = payload['data'];
      if (data is! Map<String, dynamic> ||
          data['warehouseAssignments'] is! List) {
        throw const FormatException('Invalid warehouse assignment response');
      }
      final assignments = data['warehouseAssignments'] as List;
      String? code;
      var note = 'Belum ada gudang aktif yang ditugaskan.';
      if (assignments.length == 1) {
        final item = assignments.single;
        if (item is! Map ||
            item['warehouse'] is! Map ||
            item['warehouse']['code'] is! String ||
            (item['warehouse']['code'] as String).trim().isEmpty) {
          throw const FormatException('Invalid warehouse assignment');
        }
        code = (item['warehouse']['code'] as String).trim();
        note = 'Penugasan gudang diverifikasi melalui backend.';
      } else if (assignments.length > 1) {
        note =
            'Beberapa gudang aktif. Perlu pemilihan; tidak memilih otomatis.';
      }
      if (!mounted) return;
      CheckerState.instance.update(() {
        CheckerState.instance.name =
            me.fullName.trim().isEmpty ? 'Checker' : me.fullName.trim();
        CheckerState.instance.assignedWarehouseCode = code;
      });
      setState(() {
        _email = me.email;
        _warehouse = code;
        _note = note;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      CheckerState.instance.update(() {
        CheckerState.instance.assignedWarehouseCode = null;
      });
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? 'API ${error.statusCode}: ${error.message}'
            : 'Gagal membaca assignment: $error';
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
      child: CCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(
                  child: Text('Penugasan Backend (Read-only)',
                      style: TextStyle(fontWeight: FontWeight.w800))),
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
              Text('Gudang saya: ${_warehouse ?? 'Belum ditetapkan'}'),
              Text(_note ?? '', style: const TextStyle(fontSize: 11)),
              const Text('Angka stok dan verifikasi di bawah masih DEMO.',
                  style: TextStyle(fontSize: 11)),
            ],
          ],
        ),
      ),
    );
  }
}
