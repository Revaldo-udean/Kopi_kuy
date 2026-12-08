import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../models/cart.dart';
import '../../models/gerobak_state.dart';

/// Pilih gerobak untuk Antar Kuy. Ada hitung mundur: kalau gerobak belum dipilih
/// sampai waktu habis, pesanan dibatalkan otomatis dan kembali ke Beranda.
class PilihGerobakScreen extends StatefulWidget {
  const PilihGerobakScreen({super.key});

  @override
  State<PilihGerobakScreen> createState() => _PilihGerobakScreenState();
}

class _PilihGerobakScreenState extends State<PilihGerobakScreen> {
  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      _checkExpired();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkExpired());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _checkExpired() async {
    final g = GerobakState.instance;
    if (_closing || !g.expired) return;
    _closing = true;
    g.cancel();
    Cart.instance.clear();
    _timer?.cancel();
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Pesanan dibatalkan otomatis'),
        content: const Text(
            'Gerobak belum dipilih sampai waktu habis, jadi pesanan Antar Kuy dibatalkan. Kamu bisa memesan lagi kapan saja.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Mengerti')),
        ],
      ),
    );
    if (mounted) {
      Navigator.popUntil(context, ModalRoute.withName(AppRoutes.home));
    }
  }

  String _mmss(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  void _choose(GerobakInfo g) {
    GerobakState.instance.choose(g);
    _timer?.cancel();
    // Ganti halaman ini dengan pembayaran, tombol kembali ke keranjang.
    Navigator.pushReplacementNamed(context, AppRoutes.payment);
  }

  @override
  Widget build(BuildContext context) {
    final left = GerobakState.instance.remaining;
    final urgent = left.inSeconds < 60;
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.arrow_back, color: AppColors.coffeeDark),
              ),
              const SizedBox(width: 14),
              const Text('Pilih Gerobak',
                  style: TextStyle(
                      color: AppColors.coffeeDark,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
            ]),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(top: 16),
              width: double.infinity,
              decoration: const BoxDecoration(
                  color: AppColors.creamBg,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: urgent
                            ? AppColors.dangerBg
                            : const Color(0xFFFFF3D6),
                        borderRadius: BorderRadius.circular(18)),
                    child: Row(children: [
                      Icon(Icons.timer_outlined,
                          color: urgent ? AppColors.danger : AppColors.amberDark),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Batal otomatis dalam ${_mmss(left)}',
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: urgent
                                          ? AppColors.danger
                                          : AppColors.coffeeDark)),
                              const Text(
                                  'Pilih gerobak sebelum waktu habis, kalau tidak pesanan dibatalkan.',
                                  style: TextStyle(
                                      fontSize: 12, color: AppColors.textBrown)),
                            ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  const Text('Gerobak terdekat',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.coffeeDark)),
                  const SizedBox(height: 10),
                  for (final g in gerobakList)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GestureDetector(
                        onTap: g.active
                            ? () => _choose(g)
                            : () => ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        'Gerobak ${g.no} sedang istirahat'))),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0xFFF0E3CC))),
                          child: Row(children: [
                            Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  color: g.active
                                      ? AppColors.yellow
                                      : const Color(0xFFE7E1D4),
                                  borderRadius: BorderRadius.circular(14)),
                              child: Text(g.no,
                                  style: const TextStyle(
                                      fontSize: 17, fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Riders ${g.no} · ${g.rider}',
                                        style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.coffeeDark)),
                                    Text(
                                        g.active
                                            ? '${g.distance} · tiba ±${g.eta}'
                                            : 'Sedang istirahat',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textBrown)),
                                  ]),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                  color: g.active
                                      ? AppColors.greenBg
                                      : const Color(0xFFEFE8DC),
                                  borderRadius: BorderRadius.circular(12)),
                              child: Text(g.active ? 'Aktif' : 'Istirahat',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: g.active
                                          ? AppColors.green
                                          : AppColors.textBrown)),
                            ),
                          ]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
