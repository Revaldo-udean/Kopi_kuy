import 'package:flutter/material.dart';

import '../../core/services/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../models/checker_state.dart';
import '../../widgets/menu_photo.dart';
import '../../widgets/sheets.dart';
import 'checker_widgets.dart';
import 'checker_stock.dart';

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
  CheckerStock? _stock;
  StockQueue? _pending;
  bool get _locked => _saving || _loading || _loadError != null || _pending != null;
  Map<String, int> get _onHand => _stock?.onHand ?? const <String, int>{};
  Map<String, int> get _held => _stock?.held ?? const <String, int>{};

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
    if (!mounted) return;
    if (!_loading) setState(() => _loading = true);
    final api = ApiClient();
    try {
      final latest = await readCheckerStock(api, await checkerStockToken());
      final journal = StockJournal(api.baseUrl, latest.owner);
      final raw = await journal.read();
      final queue = raw == null ? null : StockQueue.restore(raw, latest);
      if (!mounted) return;
      if (_stock == null || _stock!.owner.scope != latest.owner.scope) {
        _clearForm();
      }
      if (queue != null) {
        _clearForm();
        _replace = queue.replace;
        _note.text = (queue.lines.first['body'] as JsonRow)['reason'] as String;
        for (final line in queue.lines) {
          _c[line['name']]?.text = line['value'].toString();
        }
      }
      setState(() {
        _stock = latest;
        _pending = queue;
        _loadError = null;
        _loading = false;
      });
      CheckerState.instance.update(() {
        for (final m in checkerMenu) {
          CheckerState.instance.warehouse[m.name] = latest.available(m.name);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _stock = null;
        _loadError = e.toString();
        _loading = false;
      });
    } finally {
      api.close();
    }
  }

  void _clearForm() {
    for (final c in _c.values) {
      c.clear();
    }
    _note.clear();
  }

  int _v(String n) => int.tryParse(_c[n]!.text.trim()) ?? -1;

  Future<void> _save() async {
    if (_saving || _loading) return;
    if (StockJournal.busy) {
      snack(context, 'Tunggu penyimpanan sebelumnya selesai.');
      return;
    }
    final stock = _stock;
    if (_loadError != null || stock == null) {
      await _loadBalances();
      return;
    }
    final wasRetry = _pending != null;
    final qty = <String, int>{};
    if (!wasRetry) {
      for (final entry in _c.entries) {
        final input = entry.value.text.trim();
        if (input.isEmpty) continue;
        final n = int.tryParse(input);
        if (n == null || n < 0) {
          snack(context, 'Jumlah ${entry.key} harus angka 0 atau lebih');
          return;
        }
        qty[entry.key] = n;
      }
    }
    final note = _note.text.trim();
    final reason = note.isEmpty
        ? (_replace ? 'Koreksi fisik via Checker' : 'Stok masuk via Checker')
        : (_replace ? 'Koreksi: $note' : 'Masuk: $note');
    if (!wasRetry && reason.length > 100) {
      snack(context, 'Persingkat catatan (maksimal 100 karakter termasuk awalan).');
      return;
    }

    StockJournal.busy = true;
    setState(() => _saving = true);
    final api = ApiClient();
    var confirmed = 0;
    try {
      final token = await checkerStockToken();
      final latest = await readCheckerStock(api, token);
      if (!mounted) return;
      if (stock.owner.scope != latest.owner.scope) {
        _clearForm();
        throw StateError('Penugasan atau akun berubah. Periksa gudang.');
      }
      final journal = StockJournal(api.baseUrl, latest.owner);
      final disk = await journal.read();
      if (!mounted) return;
      if (disk != _pending?.encode()) {
        throw StateError('Antrean berubah. Periksa kembali sebelum lanjut.');
      }
      final queue = _pending ?? StockQueue.create(stock, qty, _replace, reason);
      if (!wasRetry) {
        try {
          stock.checkFresh(latest, queue.lines.map((e) => e['name'] as String));
        } on StateError {
          _clearForm();
          rethrow;
        }
      }
      if (wasRetry) {
        await queue.checkResume(latest, (id) async {
          final res = await api.get(
            '/inventory/movements?balanceId=${Uri.encodeQueryComponent(id)}&limit=50',
            token: token,
          );
          return res['data'] as List;
        });
      }
      if (!mounted) return;
      _pending = queue;
      await queue.send(
        persist: journal.write,
        post: (body) async {
          if (!mounted) throw StateError('Halaman sudah ditutup.');
          if (await checkerStockToken() != token || !mounted) {
            throw StateError('Sesi berubah. Login ulang.');
          }
          return api.post('/inventory/adjustments', body: body, token: token);
        },
        confirmed: (name, value) {
          confirmed++;
          if (!mounted) return;
          _c[name]?.clear();
          CheckerState.instance.inputWarehouse(
            {name: value}, replace: queue.replace, note: wasRetry ? 'Konfirmasi transaksi tertunda' : note,
          );
        },
      );
      if (!mounted) return;
      _pending = null;
      _clearForm();
      await _loadBalances();
      if (!mounted) return;
      if (_loadError != null) {
        snack(context, 'Stok tersimpan. Muat ulang saldo, jangan input ulang.');
        return;
      }
      checkerSuccess(context, 'Stok gudang diperbarui',
          '$confirmed produk dikonfirmasi. Saldo dimuat ulang dari server.');
    } catch (e) {
      if (!mounted) return;
      final message = e is ApiException ? 'HTTP ${e.statusCode}' : e.toString();
      if (_pending != null) _clearForm();
      await _loadBalances();
      if (!mounted) return;
      snack(context, '$confirmed dikonfirmasi. $message');
    } finally {
      StockJournal.busy = false;
      api.close();
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CheckerState.instance,
      builder: (context, _) {
        final s = CheckerState.instance;
        return PopScope(
          canPop: !_saving,
          child: CheckerPage(
          title: 'Input Stok Gudang',
          subtitle: 'Catat stok masuk atau hasil hitung fisik',
          tab: 0,
          bottom: RiderButton(
            _saving ? 'Menyimpan...' : _loading ? 'Memuat...'
                : _loadError != null ? 'Muat ulang saldo'
                : _pending != null ? 'Lanjutkan simpan' : 'Simpan Stok',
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
                      onTap: () {
                        if (_locked || _replace == e.$1) return;
                        _clearForm();
                        setState(() => _replace = e.$1);
                      },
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
            if (_stock != null)
              Text('Gudang: ${_stock!.owner.code}', style: const TextStyle(fontSize: 12)),
            if (!_saving && _pending != null && _pending!.lines.isNotEmpty)
              Text('Belum terkonfirmasi: ${_pending!.lines.map((e) => e["name"]).join(", ")}. '
                  'Lanjutkan dengan transaksi yang sama. Jangan input ulang.',
                  style: const TextStyle(fontSize: 12, color: checkerRed)),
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
                  onTap: () { if (!_loading && !_saving) _loadBalances(); },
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
                          _stock == null ? 'Saldo belum tersedia'
                              : !_onHand.containsKey(m.name) ? 'Saldo belum terdaftar'
                              : _replace && _stock!.multiple.contains(m.name)
                                  ? 'Koreksi perlu pilih batch'
                              : (_held[m.name] ?? 0) > 0
                              ? 'Tersedia ${_stock?.available(m.name) ?? 0} cup (${_held[m.name]} ditahan)'
                              : 'Stok sekarang ${_stock?.available(m.name) ?? 0} cup',
                          style: TextStyle(
                              fontSize: 11,
                              color: (_stock?.available(m.name) ?? 0) < 20
                                  ? checkerRed
                                  : AppColors.textBrown)),
                    ]),
                  ),
                  SizedBox(
                    width: 84,
                    height: 40,
                    child: TextField(
                      controller: _c[m.name],
                      enabled: !_locked && (_stock?.ids.containsKey(m.name) ?? false) &&
                          !(_replace && (_stock?.multiple.contains(m.name) ?? false)),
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
                  if (_pending == null && _stock != null && _v(m.name) >= 0)
                    _replace
                        ? '${m.name}: ${_onHand[m.name] ?? (_stock?.available(m.name) ?? 0)} -> ${_v(m.name)}'
                        : '${m.name}: ${_stock?.available(m.name) ?? 0} -> ${(_stock?.available(m.name) ?? 0) + _v(m.name)}'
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
              enabled: !_locked,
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
        ));
      },
    );
  }
}
