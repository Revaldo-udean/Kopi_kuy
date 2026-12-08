import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/checker_state.dart';
import '../../models/rider_state.dart';
import '../../widgets/sheets.dart';
import 'rider_widgets.dart';

/// Lapor Barang Rusak: pilih menu, jenis kerusakan, foto, keterangan.
class DamageReportScreen extends StatefulWidget {
  const DamageReportScreen({super.key});

  @override
  State<DamageReportScreen> createState() => _DamageReportScreenState();
}

class _DamageReportScreenState extends State<DamageReportScreen> {
  String? _menu;
  String? _type;
  bool _photo = false;
  bool _rejected = false;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<String?> _pick(String title, List<String> opts) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
              padding: const EdgeInsets.all(16),
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800))),
          for (final o in opts)
            ListTile(title: Text(o), onTap: () => Navigator.pop(ctx, o)),
        ]),
      ),
    );
  }

  void _submit() {
    final s0 = RiderState.instance;
    if (_menu == null || _type == null) {
      snack(context, 'Pilih menu dan jenis kerusakan dulu');
      return;
    }
    if (!_photo) {
      setState(() => _rejected = true);
      return;
    }
    CheckerState.instance.addReport(s0.cart, s0.name, _menu!, _type!, _note.text.trim());
    setState(() => _rejected = false);
    showRiderSuccess(context, 'Laporan diterima! Menunggu validasi checker.', onButton: () {
      Navigator.pop(context);
    });
  }

  Widget _field(String label, String? value, String placeholder,
      VoidCallback onTap, {String? sub}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFECE5D6),
            borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800)),
                  Text(value ?? placeholder,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  if (sub != null)
                    Text(sub, style: const TextStyle(fontSize: 10)),
                ]),
          ),
          const Icon(Icons.keyboard_arrow_down),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = RiderState.instance;
    return RiderScaffold(
      navIndex: 0,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GestureDetector(
              onTap: () => Navigator.pop(context),
              child: const Icon(Icons.arrow_back, color: riderDark)),
          const SizedBox(width: 8),
          const Text('Lapor Barang Rusak',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 12),
        _field('Pilih menu', _menu, 'Pilih menu', () async {
          final r = await _pick('Pilih menu',
              [for (final m in riderMenu) m.name]);
          if (r != null) setState(() => _menu = r);
        }, sub: _menu == null ? null : 'Tersisa ${s.sisa(_menu!)}'),
        _field('Jenis kerusakan', _type, 'Pilih Jenis', () async {
          final r = await _pick(
              'Jenis kerusakan', ['Pecah', 'Kembung', 'Gagal mutu']);
          if (r != null) setState(() => _type = r);
        }),
        if (_rejected)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: const Color(0xFFE5534B),
                borderRadius: BorderRadius.circular(12)),
            child: Text(
                'Peringatan dari checker\nLaporan "${_menu ?? 'barang'}" ditolak: foto kurang jelas. Harap foto ulang dengan bukti yang lebih jelas.',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ),
        GestureDetector(
          onTap: () => setState(() {
            _photo = !_photo;
            if (_photo) _rejected = false;
          }),
          child: Container(
            height: 120,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(_photo ? Icons.check_circle : Icons.photo_camera,
                  size: 40, color: _photo ? AppColors.green : riderDark),
              const SizedBox(height: 6),
              Text(_photo ? 'Foto terpilih (ketuk untuk ganti)' : 'Unggah foto',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const Text('mohon foto kerusakan produk dengan jelas',
                  style: TextStyle(fontSize: 10)),
            ]),
          ),
        ),
        TextField(
          controller: _note,
          maxLines: 3,
          decoration: InputDecoration(
              hintText: 'tambahkan keterangan (opsional)',
              filled: true,
              fillColor: AppColors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none)),
        ),
        const SizedBox(height: 14),
        RiderButton('Laporkan', onTap: _submit),
      ]),
    );
  }
}
