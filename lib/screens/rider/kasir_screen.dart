import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/rider_state.dart';
import '../../widgets/sheets.dart';
import 'rider_widgets.dart';

/// Kasir Gerobak: pilih jumlah tiap menu, lalu bayar Tunai atau QRIS.
class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  final Map<String, int> _qty = {for (final m in riderMenu) m.name: 0};

  int get _total =>
      riderMenu.fold(0, (a, m) => a + m.price * (_qty[m.name] ?? 0));

  void _pay(bool qris) {
    if (_total == 0) {
      snack(context, 'Pilih menu dulu ya');
      return;
    }
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => PayScreen(
                qty: Map.of(_qty), total: _total, qris: qris)));
  }

  @override
  Widget build(BuildContext context) {
    final s = RiderState.instance;
    return RiderScaffold(
      navIndex: 0,
      child: Column(children: [
        Row(children: [
          GestureDetector(
              onTap: () => Navigator.pop(context),
              child: const Icon(Icons.arrow_back, color: riderDark)),
          const SizedBox(width: 8),
          const Text('Kasir Gerobak',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 12),
        for (final m in riderMenu)
          MenuQtyRow(
            menu: m,
            sub: s.sisa(m.name) == 0
                ? 'Sisa : Habis'
                : 'Sisa : ${s.sisa(m.name)}',
            qty: _qty[m.name]!,
            max: s.sisa(m.name),
            onChanged: (v) => setState(() => _qty[m.name] = v),
          ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: Text('Total : ${fmt(_total)}',
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 10),
        _payBtn('Tunai', Icons.payments_outlined, () => _pay(false)),
        const SizedBox(height: 10),
        _payBtn('QRIS', Icons.qr_code_2, () => _pay(true)),
      ]),
    );
  }

  Widget _payBtn(String t, IconData i, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF9B9487))),
          child: Row(children: [
            Text(t,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const Spacer(),
            Icon(i, size: 28),
          ]),
        ),
      );
}

/// Layar pembayaran: Tunai (geser "transaksi selesai") atau QRIS.
class PayScreen extends StatefulWidget {
  const PayScreen(
      {super.key, required this.qty, required this.total, required this.qris});
  final Map<String, int> qty;
  final int total;
  final bool qris;

  @override
  State<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends State<PayScreen> {
  bool _confirmed = false;

  void _finish() {
    RiderState.instance.sell(widget.qty, qris: widget.qris);
    showRiderSuccess(context, 'Transaksi selesai!', button: 'Kembali ke Beranda',
        onButton: () => goRiderTab(context, 0));
  }

  void _detail() {
    final rows = riderMenu.where((m) => (widget.qty[m.name] ?? 0) > 0);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Detail Pesanan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final m in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Expanded(child: Text('${widget.qty[m.name]}x ${m.name}')),
                  Text(fmt(m.price * widget.qty[m.name]!)),
                ]),
              ),
            const Divider(),
            Row(children: [
              const Expanded(
                  child: Text('Total',
                      style: TextStyle(fontWeight: FontWeight.w800))),
              Text(fmt(widget.total),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 14),
            SlideAction('Geser untuk pembayaran diterima',
                color: const Color(0xFFD6EEF0),
                textColor: riderTeal, onDone: () {
              Navigator.pop(ctx);
              _finish();
            }),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RiderScaffold(
      navIndex: 0,
      child: Column(children: [
        Row(children: [
          GestureDetector(
              onTap: () => Navigator.pop(context),
              child: const Icon(Icons.arrow_back, color: riderDark)),
          const SizedBox(width: 8),
          Text(widget.qris ? 'QRIS' : 'Tunai',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 12),
        RiderCard(
          child: Column(children: [
            if (widget.qris) ...[
              SizedBox(
                  width: 190,
                  height: 190,
                  child: CustomPaint(painter: _MiniQr())),
              const SizedBox(height: 8),
              const Text('Nominal terkunci',
                  style: TextStyle(fontSize: 12, color: riderMuted)),
            ] else
              const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Tunai',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800))),
            Text(fmt(widget.total),
                style:
                    const TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
            Text('Kopi Kuy • Gerobak ${RiderState.instance.cart} • Bang ${RiderState.instance.name}',
                style: const TextStyle(fontSize: 12, color: riderMuted)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => setState(() => _confirmed = !_confirmed),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                    color: _confirmed
                        ? AppColors.greenBg
                        : const Color(0xFFFBEBD0),
                    borderRadius: BorderRadius.circular(10)),
                child: Text(
                    _confirmed ? '● Pembayaran dikonfirmasi' : '● Menunggu konfirmasi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _confirmed ? AppColors.green : AppColors.amberDark)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        if (widget.qris)
          RiderButton('Lihat Detail Pesanan',
              color: riderTeal, icon: Icons.receipt_long, onTap: _detail)
        else
          SlideAction('Geser untuk transaksi selesai',
              color: riderTeal, textColor: Colors.white, onDone: _finish),
      ]),
    );
  }
}

class _MiniQr extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.black;
    const n = 25;
    final c = size.width / n;
    var seed = 11;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        final finder = (x < 7 && y < 7) || (x >= n - 7 && y < 7) || (x < 7 && y >= n - 7);
        if (finder) {
          final fx = x < 7 ? x : x - (n - 7);
          final fy = y < 7 ? y : y - (n - 7);
          final edge = fx == 0 || fy == 0 || fx == 6 || fy == 6;
          final core = fx >= 2 && fx <= 4 && fy >= 2 && fy <= 4;
          if (edge || core) canvas.drawRect(Rect.fromLTWH(x * c, y * c, c, c), p);
        } else if (seed % 3 == 0) {
          canvas.drawRect(Rect.fromLTWH(x * c, y * c, c, c), p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
