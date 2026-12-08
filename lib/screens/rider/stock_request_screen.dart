import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/checker_state.dart';
import '../../models/rider_state.dart';
import '../../widgets/city_map.dart';
import '../../widgets/sheets.dart';
import 'rider_widgets.dart';

/// Permintaan Stok: Refill stock (hari ini) atau Pesan stock besok.
class StockRequestScreen extends StatefulWidget {
  const StockRequestScreen({super.key});

  @override
  State<StockRequestScreen> createState() => _StockRequestScreenState();
}

class _StockRequestScreenState extends State<StockRequestScreen> {
  int _mode = 0; // 0 pilih, 1 refill hari ini, 2 pesan besok
  late Map<String, int> _qty;
  bool _sent = false;

  void _start(int mode) {
    setState(() {
      _mode = mode;
      _sent = false;
      _qty = {for (final m in riderMenu) m.name: mode == 1 ? 3 : 15};
    });
  }

  int get _total => riderMenu.fold(0, (a, m) => a + m.price * _qty[m.name]!);

  @override
  Widget build(BuildContext context) {
    return RiderScaffold(
      navIndex: 0,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          GestureDetector(
              onTap: () => _mode == 0 || _sent
                  ? Navigator.pop(context)
                  : setState(() => _mode = 0),
              child: const Icon(Icons.arrow_back, color: riderDark)),
          const SizedBox(width: 8),
          const Text('Permintaan Stok',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 12),
        if (_mode == 0) ...[
          RiderCard(
              color: const Color(0xFFE7E1D4),
              child: const Text('Berlaku : Senin 02 Oktober 2026',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800))),
          const SizedBox(height: 12),
          RiderSoftButton('Refill stock', onTap: () => _start(1)),
          const SizedBox(height: 10),
          RiderSoftButton('Pesan stock besok', onTap: () => _start(2)),
        ] else ...[
          RiderCard(
              color: const Color(0xFFE7E1D4),
              child: Text(
                  _mode == 1
                      ? 'Berlaku : Refill stock hari ini'
                      : 'Berlaku : Senin 02 Oktober 2026',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800))),
          const SizedBox(height: 10),
          for (final m in riderMenu)
            MenuQtyRow(
                menu: m,
                sub: 'Tersisa ${RiderState.instance.sisa(m.name)}',
                qty: _qty[m.name]!,
                onChanged: (v) => setState(() => _qty[m.name] = v)),
          Row(children: [
            const Expanded(
                child: Text('Total',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
            Text(fmt(_total),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 10),
          if (_mode == 2) ...[
            RiderSoftButton('Salin pesanan kemarin', icon: Icons.history,
                onTap: () {
              setState(() {
                for (final m in riderMenu) {
                  _qty[m.name] = 15;
                }
              });
              snack(context, 'Pesanan kemarin disalin');
            }),
            const SizedBox(height: 10),
          ],
          SlideAction('Geser untuk kirim', onDone: () {
            if (_total == 0) {
              snack(context, 'Isi jumlah dulu ya');
              return;
            }
            setState(() => _sent = true);
            final r = RiderState.instance;
            if (_mode == 1) {
              CheckerState.instance.addRefill(r.cart, r.name, Map.of(_qty));
              showRiderSuccess(context, 'Pesanan Refill Terkirim!',
                  button: 'Lihat posisi', onButton: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => RefillTrackScreen(qty: Map.of(_qty))));
              });
            } else {
              CheckerState.instance.addStockOrder(r.cart, r.name, Map.of(_qty));
              showRiderSuccess(context, 'Pesanan Terkirim', onButton: () {
                Navigator.pop(context);
              });
            }
          }),
        ],
      ]),
    );
  }
}

/// Posisi pengantar refill + tombol "Refill Diterima".
class RefillTrackScreen extends StatelessWidget {
  const RefillTrackScreen({super.key, required this.qty});
  final Map<String, int> qty;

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
          const Text('Refill',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 12),
        RiderCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 150,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(fit: StackFit.expand, children: [
                  CustomPaint(painter: CityMapPainter()),
                  const Positioned(
                      left: 20, top: 14, child: Icon(Icons.circle, color: AppColors.green, size: 16)),
                  const Positioned(right: 30, bottom: 20, child: RiderMarker('Kuy 503')),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            const Text('5 menit lagi sampai!',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.amberDark)),
            Text('${s.name} (${s.cart})',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            for (final m in riderMenu)
              Text('${qty[m.name]} ${m.name}', style: const TextStyle(fontSize: 12)),
            const Divider(height: 22),
            const Text('Titik Antar',
                style: TextStyle(fontWeight: FontWeight.w800)),
            const Text('Lobi Gedung B',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            SlideAction('Geser untuk refill diterima', onDone: () {
              s.refill(qty);
              showRiderSuccess(context, 'Stok sudah ditambahkan!',
                  onButton: () => goRiderTab(context, 0));
            }),
          ]),
        ),
      ]),
    );
  }
}
