import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/rider_state.dart';
import '../../widgets/city_map.dart';
import '../../widgets/sheets.dart';
import 'rider_recap_screens.dart';
import 'rider_widgets.dart';

/// Pesanan Online (Antar Kuy!): terima/tolak, antar, selesaikan, lalu riwayat.
class OnlineOrdersScreen extends StatelessWidget {
  const OnlineOrdersScreen({super.key});

  Future<void> _reject(BuildContext context, OnlineOrder o) async {
    final c = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Tolak Pesanan?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            TextField(
              controller: c,
              maxLines: 3,
              decoration: const InputDecoration(
                  hintText: '(wajib tuliskan alasan)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close,
                      color: AppColors.danger, size: 36)),
              IconButton(
                  onPressed: () {
                    if (c.text.trim().isEmpty) {
                      snack(ctx, 'Tuliskan alasan penolakan dulu');
                      return;
                    }
                    RiderState.instance.reject(o, c.text.trim());
                    Navigator.pop(ctx);
                    snack(context, 'Pesanan ditolak');
                  },
                  icon: const Icon(Icons.check,
                      color: AppColors.green, size: 36)),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RiderState.instance,
      builder: (context, _) {
        final s = RiderState.instance;
        final o = s.incoming;
        return RiderScaffold(
          navIndex: 0,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.arrow_back, color: riderDark)),
              const SizedBox(width: 8),
              const Text('Pesanan Online',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 12),
            if (o == null)
              const RiderCard(
                  child: Text('Belum ada pesanan masuk. Tunggu ya!'))
            else
              RiderCard(
                padding: 16,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Antar Kuy!',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w800)),
                                    Text(
                                        o.status == 'baru'
                                            ? 'Telah dibayar!'
                                            : 'Sedang berlangsung!',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: o.status == 'baru'
                                                ? AppColors.green
                                                : AppColors.amberDark)),
                                  ]),
                            ),
                            if (o.status == 'baru')
                              GestureDetector(
                                onTap: () => _reject(context, o),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                      color: AppColors.amberDark,
                                      borderRadius: BorderRadius.circular(8)),
                                  child: const Text('(berikan alasan)',
                                      style: TextStyle(
                                          color: Colors.white, fontSize: 12)),
                                ),
                              ),
                          ]),
                      if (o.status == 'berjalan') ...[
                        const SizedBox(height: 10),
                        const SizedBox(height: 130, child: _RouteMap()),
                      ],
                      const SizedBox(height: 10),
                      Text(o.customer,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(o.items, style: const TextStyle(fontSize: 12)),
                      const Divider(height: 24),
                      const Text('Titik Antar',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800)),
                      Text(o.point,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(o.address, style: const TextStyle(fontSize: 12)),
                      const SizedBox(height: 14),
                      Center(
                          child: Text(
                              'Kopi Kuy • Gerobak ${s.cart} • Bang ${s.name}',
                              style: const TextStyle(
                                  fontSize: 12, color: riderMuted))),
                      const SizedBox(height: 8),
                      if (o.status == 'baru')
                        SlideAction('Geser untuk terima pesanan',
                            onDone: () {
                          s.accept(o);
                          snack(context, 'Pesanan diterima, ayo antar!');
                        })
                      else
                        SlideAction('Geser untuk selesaikan pesanan',
                            onDone: () {
                          s.finish(o);
                          showRiderSuccess(context, 'Pesanan selesai diantar!');
                        }),
                    ]),
              ),
            const SizedBox(height: 16),
            const Text('Riwayat Antar Kuy!',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            for (final d in s.doneOrders)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GestureDetector(
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => RiderOrderDetailScreen(order: d))),
                  child: RiderCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pesanan No.${d.id}',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                  d.status == 'ditolak'
                                      ? 'Ditolak: ${d.reason}'
                                      : 'Selesai - ${d.customer}',
                                  style: const TextStyle(fontSize: 12)),
                              Flexible(
                                child: Text(d.items,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12)),
                              ),
                              Text(fmt(d.total),
                                  style: const TextStyle(fontSize: 12)),
                            ]),
                        const SizedBox(height: 4),
                        const Text('Ketuk untuk lihat detail',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: riderMuted)),
                      ]),
                ),
                ),
              ),
          ]),
        );
      },
    );
  }
}

class _RouteMap extends StatelessWidget {
  const _RouteMap();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(fit: StackFit.expand, children: [
        CustomPaint(painter: CityMapPainter()),
        CustomPaint(painter: _RoutePainter()),
        const Positioned(left: 24, top: 10, child: RiderMarker('Riders 503')),
        const Positioned(
            right: 24, bottom: 6, child: Icon(Icons.location_on, color: riderDark, size: 30)),
      ]),
    );
  }
}

class _RoutePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = riderDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final path = Path()
      ..moveTo(size.width * 0.15, size.height * 0.3)
      ..lineTo(size.width * 0.15, size.height * 0.55)
      ..lineTo(size.width * 0.75, size.height * 0.55)
      ..lineTo(size.width * 0.75, size.height * 0.8);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
