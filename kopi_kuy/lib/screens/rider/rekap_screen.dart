import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/checker_state.dart';
import '../../models/rider_state.dart';
import '../../widgets/sheets.dart';
import 'rider_widgets.dart';

/// Rekap dan Absen: tabel stok, rekap keuangan, performa, absen, kartu setoran.
class RekapScreen extends StatelessWidget {
  const RekapScreen({super.key});

  Widget _row(List<String> c, {bool head = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(
              flex: 3,
              child: Text(c[0],
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: head ? FontWeight.w800 : FontWeight.w500))),
          for (final x in c.skip(1))
            Expanded(
                child: Text(x,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: head ? FontWeight.w800 : FontWeight.w500))),
        ]),
      );

  Widget _kv(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(
              child: Text(a,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700))),
          Text(b,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
        ]),
      );

  void _absen(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: riderPanel,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                    color: riderCard, borderRadius: BorderRadius.circular(8)),
                child: const Text('Hari : Senin 02 Oktober 2026',
                    style:
                        TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
            const SizedBox(height: 14),
            RiderButton('Absen pagi', onTap: () {
              Navigator.pop(ctx);
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ScanAbsenScreen(morning: true)));
            }),
            const SizedBox(height: 10),
            RiderButton('Absen sore', onTap: () {
              Navigator.pop(ctx);
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ScanAbsenScreen(morning: false)));
            }),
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
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
          child: Column(children: [
            RiderCard(
                color: riderCard,
                padding: 8,
                child: const Text('Hari : Senin 02 Oktober 2026',
                    style:
                        TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
            const SizedBox(height: 10),
            RiderCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Rekap hari ini',
                        style:
                            TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    _row(['', 'Diterima', 'Terjual', 'Rusak', 'Sisa'],
                        head: true),
                    for (final m in riderMenu)
                      _row([
                        '${m.name} (${s.received})',
                        '${s.received}',
                        '${s.sold(m.name)}',
                        '${s.broken[m.name]}',
                        '${s.sisa(m.name)}',
                      ]),
                  ]),
            ),
            const SizedBox(height: 10),
            RiderCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Rekap keuangan',
                        style:
                            TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    _kv('Tunai', fmt(s.cashToday)),
                    _kv('QRIS', fmt(s.qrisToday)),
                    _kv('Tunai disetor', fmt(s.cardSent ? s.cashDeposited : 0)),
                  ]),
            ),
            const SizedBox(height: 10),
            RiderCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Performa & Poin',
                        style:
                            TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    const Text('Rating rata - rata : 4.9 (43 ulasan)',
                        style: TextStyle(fontSize: 11)),
                    Text('Poin performa : ${s.points ~/ 9} Poin',
                        style: const TextStyle(fontSize: 11)),
                  ]),
            ),
            const SizedBox(height: 12),
            RiderButton('Absen', onTap: () => _absen(context)),
            const SizedBox(height: 10),
            RiderButton(s.cardSent ? 'Kartu sudah disetor' : 'Kirim kartu setoran',
                onTap: s.cardSent
                    ? () => snack(context, 'Kartu setoran hari ini sudah dikirim')
                    : () {
                        s.sendCard();
                        showRiderSuccess(context, 'Kartu berhasil disetor!');
                      }),
          ]),
        );
      },
    );
  }
}

/// Scan QR absen (kamera disimulasikan: ketuk "Scan QR absen").
class ScanAbsenScreen extends StatelessWidget {
  const ScanAbsenScreen({super.key, required this.morning});
  final bool morning;

  Future<void> _scan(BuildContext context) async {
    final s = RiderState.instance;
    if (morning) {
      final ok = await _stockCheck(context);
      if (ok != true) return;
    }
    s.attend(morning);
    CheckerState.instance.riderAttended(s.cart, s.name, morning);
    if (!context.mounted) return;
    showRiderSuccess(
        context, 'Absen ${morning ? 'pagi' : 'sore'} berhasil!',
        onButton: () => goRiderTab(context, 2));
  }

  Future<bool?> _stockCheck(BuildContext context) {
    final c = TextEditingController();
    return showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Stok sesuai?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            TextField(
              controller: c,
              maxLines: 2,
              decoration: const InputDecoration(
                  hintText: '(tuliskan jika tidak sesuai)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              IconButton(
                  onPressed: () {
                    if (c.text.trim().isEmpty) {
                      snack(ctx, 'Tuliskan stok yang tidak sesuai');
                      return;
                    }
                    RiderState.instance.notifications
                        .insert(0, 'Stok tidak sesuai: ${c.text.trim()}');
                    Navigator.pop(ctx, true);
                  },
                  icon: const Icon(Icons.close,
                      color: AppColors.danger, size: 36)),
              IconButton(
                  onPressed: () => Navigator.pop(ctx, true),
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
    return RiderScaffold(
      navIndex: 2,
      child: Column(children: [
        RiderCard(
          color: riderCard,
          padding: 8,
          child: const Text('Hari : Senin 02 Oktober 2026',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 10),
        RiderCard(
          padding: 16,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Absen ${morning ? 'pagi' : 'sore'}',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Container(
              height: 230,
              decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: riderTeal, width: 3)),
              alignment: Alignment.center,
              child: const Icon(Icons.qr_code_scanner,
                  color: Colors.white24, size: 90),
            ),
            const SizedBox(height: 14),
            Center(
                child: Text(
                    'Kopi Kuy • Gerobak ${RiderState.instance.cart} • Bang ${RiderState.instance.name}',
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textBrown))),
          ]),
        ),
        const SizedBox(height: 14),
        RiderButton('Scan QR absen',
            color: riderTeal,
            icon: Icons.qr_code_scanner,
            onTap: () => _scan(context)),
      ]),
    );
  }
}
