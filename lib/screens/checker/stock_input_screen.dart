import 'package:flutter/material.dart';

import '../../core/services/api_client.dart';
import '../../core/services/session_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../models/checker_state.dart';
import '../../widgets/menu_photo.dart';
import '../../widgets/sheets.dart';
import 'checker_widgets.dart';

/// Input Stok Gudang: tambah stok masuk dari supplier, atau koreksi hasil hitung fisik.
class StockInputScreen extends StatefulWidget {
  const StockInputScreen({super.key});

  @override
  State<StockInputScreen> createState() => _StockInputScreenState();
}

class _StockInputScreenState extends State<StockInputScreen> {
  bool _replace = false; // false = stok masuk, true = koreksi
  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  final Map<String, String> _balanceIds = {};
  final Map<String, int> _onHand = {};
  final Map<String, int> _held = {};
  final Map<String, TextEditingController> _c = {
    for (final m in checkerMenu) m.name: TextEditingController()
  };
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadBalances();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    _note.dispose();
    super.dispose();
  }

  Future<void> _loadBalances() async {
    try {
      final token = await SessionStorage().readValidToken();
      if (token == null) throw StateError('Sesi Checker tidak tersedia');
      final api = ApiClient();
      final whRes = await api.get('/inventory/warehouses', token: token);
      final whList = whRes['data'];
      if (whList is! List || whList.isEmpty) {
        throw StateError('Data gudang tidak ditemukan');
      }
      final whId = whList.first['id'].toString();
      final balRes = await api.get(
        '/inventory/balances?warehouseId=$whId&limit=100',
        token: token,
      );
      final rows = balRes['data'];
      if (rows is! List) throw StateError('Respons saldo gudang tidak valid');

      final ids = <String, String>{};
      final bestExp = <String, String>{};
      final sumOnHand = <String, int>{};
      final sumHeld = <String, int>{};

      for (final row in rows) {
        if (row is! Map || row['bucket'] != 'AVAILABLE') continue;
        final batch = row['batch'];
        final product = batch is Map ? batch['product'] : null;
        final name = product is Map ? product['name']?.toString() : null;
        if (name == null || name.isEmpty) continue;

        final onHand =
            int.tryParse((row['quantityOnHand'] ?? '0').toString()) ?? 0;
        final held =
            int.tryParse((row['quantityHeld'] ?? '0').toString()) ?? 0;
        final exp = (batch is Map ? batch['expiresAt']?.toString() : null) ??
            '9999-12-31';

        sumOnHand[name] = (sumOnHand[name] ?? 0) + onHand;
        sumHeld[name] = (sumHeld[name] ?? 0) + held;
        if (!ids.containsKey(name) || exp.compareTo(bestExp[name]!) < 0) {
          ids[name] = row['id'].toString();
          bestExp[name] = exp;
        }
      }

      if (!mounted) return;
      CheckerState.instance.update(() {
        sumOnHand.forEach((name, oh) {
          final h = sumHeld[name] ?? 0;
          CheckerState.instance.warehouse[name] = oh > h ? oh - h : 0;
        });
      });
      setState(() {
        _balanceIds
          ..clear()
          ..addAll(ids);
        _onHand
          ..clear()
          ..addAll(sumOnHand);
        _held
          ..clear()
          ..addAll(sumHeld);
        _loadError = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
      });
    }
  }

  int _v(String n) => int.tryParse(_c[n]!.text.trim()) ?? -1;

  Future<void> _save() async {
    if (_saving) return;
    final qty = <String, int>{};
    for (final m in checkerMenu) {
      final t = _c[m.name]!.text.trim();
      if (t.isEmpty) continue;
      final v = int.tryParse(t);
      if (v == null || v < 0) {
        snack(context, 'Jumlah ${m.name} harus angka 0 atau lebih');
        return;
      }
      qty[m.name] = v;
    }
    if (qty.isEmpty || (!_replace && qty.values.every((e) => e == 0))) {
      snack(context, 'Isi jumlah minimal satu menu dulu');
      return;
    }

    if (_balanceIds.isEmpty) {
      await _loadBalances();
      if (!mounted) return;
      if (_balanceIds.isEmpty) {
        snack(context, 'Saldo gudang gagal dimuat: ${_loadError ?? "-"}');
        return;
      }
    }

    final changes = <MapEntry<String, int>>[];
    for (final e in qty.entries) {
      final name = e.key;
      final v = e.value;
      if (!_balanceIds.containsKey(name)) {
        snack(context, 'Balance produk $name tidak ditemukan di gudang');
        return;
      }
      final curOh = _onHand[name] ?? 0;
      final curH = _held[name] ?? 0;
      if (_replace && v < curH) {
        snack(context, '$name sedang ditahan $curH cup, koreksi minimal $curH');
        return;
      }
      final delta = _replace ? (v - curOh) : v;
      if (delta != 0) changes.add(MapEntry(name, delta));
    }

    if (changes.isEmpty) {
      snack(context, 'Tidak ada perubahan jumlah stok');
      return;
    }

    setState(() => _saving = true);
    final rawNote = _note.text.trim();
    final reasonFull = rawNote.isEmpty
        ? (_replace ? 'Koreksi fisik via Checker' : 'Stok masuk via Checker')
        : (_replace ? 'Koreksi: $rawNote' : 'Masuk: $rawNote');
    final reason =
        reasonFull.length > 100 ? reasonFull.substring(0, 100) : reasonFull;
    final ts = DateTime.now().millisecondsSinceEpoch;
    final applied = <String, int>{};

    try {
      final token = await SessionStorage().readValidToken();
      if (token == null) throw StateError('Sesi Checker tidak tersedia');
      final api = ApiClient();
      for (var i = 0; i < changes.length; i++) {
        final name = changes[i].key;
        final delta = changes[i].value;
        final slug = name
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '-');
        await api.post(
          '/inventory/adjustments',
          body: {
            'operationKey': 'adj-$ts-$slug-$i',
            'balanceId': _balanceIds[name]!,
            'deltaOnHand': delta,
            'deltaHeld': 0,
            'reason': reason,
          },
          token: token,
        );
        applied[name] = qty[name]!;
      }

      CheckerState.instance
          .inputWarehouse(applied, replace: _replace, note: rawNote);
      await _loadBalances();
      if (!mounted) return;
      for (final c in _c.values) {
        c.clear();
      }
      _note.clear();
      setState(() => _saving = false);
      checkerSuccess(
        context,
        'Stok gudang diperbarui',
        _replace
            ? 'Jumlah hasil hitung fisik disimpan ke database.'
            : 'Stok masuk ditambahkan ke database.',
      );
    } catch (e) {
      if (applied.isNotEmpty) {
        CheckerState.instance
            .inputWarehouse(applied, replace: _replace, note: rawNote);
        await _loadBalances();
      }
      if (!mounted) return;
      setState(() => _saving = false);
      snack(context, 'Gagal simpan stok: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CheckerState.instance,
      builder: (context, _) {
        final s = CheckerState.instance;
        return CheckerPage(
          title: 'Input Stok Gudang',
          subtitle: 'Catat stok masuk atau hasil hitung fisik',
          tab: 0,
          bottom: RiderButton(
            _saving ? 'Menyimpan...' : 'Simpan Stok',
            onTap: _save,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                  color: const Color(0xFFF1E9D8),
                  borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                for (final e in const [(false, 'Stok masuk'), (true, 'Koreksi stok')])
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _replace = e.$1),
                      child: Container(
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: _replace == e.$1
                                ? AppColors.white
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8)),
                        child: Text(e.$2,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: _replace == e.$1
                                    ? FontWeight.w800
                                    : FontWeight.w500)),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 8),
            Text(
                _replace
                    ? 'Jumlah yang kamu isi akan MENGGANTIKAN stok fisik (on hand) sekarang.'
                    : 'Jumlah yang kamu isi akan DITAMBAHKAN ke stok sekarang.',
                style: const TextStyle(fontSize: 11, color: AppColors.textBrown)),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Memuat saldo gudang...',
                    style: TextStyle(fontSize: 11, color: AppColors.amberDark)),
              )
            else if (_loadError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: GestureDetector(
                  onTap: _loadBalances,
                  child: Text('Gagal muat saldo: $_loadError (ketuk coba lagi)',
                      style: const TextStyle(fontSize: 11, color: checkerRed)),
                ),
              ),
            const SizedBox(height: 12),
            for (final m in checkerMenu)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: checkerLine)),
                child: Row(children: [
                  MenuPhoto(m.name, size: 56),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.name,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700)),
                      Text(
                          (_held[m.name] ?? 0) > 0
                              ? 'Tersedia ${s.warehouse[m.name] ?? 0} cup (${_held[m.name]} ditahan)'
                              : 'Stok sekarang ${s.warehouse[m.name] ?? 0} cup',
                          style: TextStyle(
                              fontSize: 11,
                              color: (s.warehouse[m.name] ?? 0) < 20
                                  ? checkerRed
                                  : AppColors.textBrown)),
                    ]),
                  ),
                  SizedBox(
                    width: 84,
                    height: 40,
                    child: TextField(
                      controller: _c[m.name],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                      decoration: InputDecoration(
                          hintText: _replace ? 'jadi' : '+ cup',
                          contentPadding: EdgeInsets.zero,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10))),
                    ),
                  ),
                ]),
              ),
            Builder(builder: (_) {
              final parts = [
                for (final m in checkerMenu)
                  if (_v(m.name) >= 0)
                    _replace
                        ? '${m.name}: ${_onHand[m.name] ?? (s.warehouse[m.name] ?? 0)} -> ${_v(m.name)}'
                        : '${m.name}: ${s.warehouse[m.name] ?? 0} -> ${(s.warehouse[m.name] ?? 0) + _v(m.name)}'
              ];
              if (parts.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CCard(
                  color: const Color(0xFFFFF7E0),
                  child: Text('Hasil: ${parts.join(' · ')}',
                      style: const TextStyle(fontSize: 11.5)),
                ),
              );
            }),
            TextField(
              controller: _note,
              decoration: InputDecoration(
                  hintText: 'Catatan (opsional), misalnya nama supplier',
                  filled: true,
                  fillColor: AppColors.white,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: checkerLine))),
            ),
            const SizedBox(height: 18),
            const Text('Riwayat input stok',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            CCard(
              padding: 0,
              child: Column(children: [
                for (var i = 0; i < s.stockLog.length && i < 8; i++)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                        border: Border(
                            bottom: BorderSide(color: checkerLine))),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.history, size: 16, color: AppColors.amberDark),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(s.stockLog[i].text,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                          Text(s.stockLog[i].time,
                              style: const TextStyle(
                                  fontSize: 10, color: AppColors.textBrown)),
                        ]),
                      ),
                    ]),
                  ),
              ]),
            ),
          ]),
        );
      },
    );
  }
}
