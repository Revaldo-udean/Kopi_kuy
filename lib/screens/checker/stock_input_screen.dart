import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/checker_state.dart';
import '../../widgets/sheets.dart';
import '../../widgets/menu_photo.dart';
import 'checker_widgets.dart';

/// Input Stok Gudang: tambah stok masuk dari supplier, atau koreksi hasil hitung fisik.
class StockInputScreen extends StatefulWidget {
  const StockInputScreen({super.key});

  @override
  State<StockInputScreen> createState() => _StockInputScreenState();
}

class _StockInputScreenState extends State<StockInputScreen> {
  bool _replace = false; // false = stok masuk, true = koreksi
  final Map<String, TextEditingController> _c = {
    for (final m in checkerMenu) m.name: TextEditingController()
  };
  final _note = TextEditingController();

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    _note.dispose();
    super.dispose();
  }

  int _v(String n) => int.tryParse(_c[n]!.text.trim()) ?? -1;

  void _save() {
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
    CheckerState.instance
        .inputWarehouse(qty, replace: _replace, note: _note.text.trim());
    for (final c in _c.values) {
      c.clear();
    }
    _note.clear();
    checkerSuccess(context, 'Stok gudang diperbarui',
        _replace ? 'Jumlah hasil hitung fisik sudah disimpan.' : 'Stok masuk sudah ditambahkan ke gudang.');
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
          bottom: RiderButton('Simpan Stok', onTap: _save),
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
                    ? 'Jumlah yang kamu isi akan MENGGANTIKAN stok sekarang (hasil hitung fisik).'
                    : 'Jumlah yang kamu isi akan DITAMBAHKAN ke stok sekarang.',
                style: const TextStyle(fontSize: 11, color: AppColors.textBrown)),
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
                      Text('Stok sekarang ${s.warehouse[m.name]} cup',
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
                    '${m.name}: ${s.warehouse[m.name]} → ${_replace ? _v(m.name) : (s.warehouse[m.name]! + _v(m.name))}'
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
                    decoration: BoxDecoration(
                        border: const Border(
                            bottom: BorderSide(color: checkerLine))),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.history, size: 16, color: AppColors.amberDark),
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
