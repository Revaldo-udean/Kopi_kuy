import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/checker_state.dart';
import '../../widgets/fake_qr.dart';
import '../../widgets/sheets.dart';
import 'checker_widgets.dart';

/// Buat QR absen (pagi/sore). Rider memindai QR ini di menu Rekap dan Absen.
class AbsenQrScreen extends StatefulWidget {
  const AbsenQrScreen({super.key, required this.morning});
  final bool morning;

  @override
  State<AbsenQrScreen> createState() => _AbsenQrScreenState();
}

class _AbsenQrScreenState extends State<AbsenQrScreen> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  String _mmss(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final s = CheckerState.instance;
    final label = widget.morning ? 'Pagi' : 'Sore';
    final qr = s.activeQr(widget.morning);
    final left = qr == null ? Duration.zero : qr.expires.difference(DateTime.now());
    return CheckerPage(
      title: 'QR Absen $label',
      subtitle: 'Tunjukkan ke rider, berlaku 10 menit',
      tab: 1,
      bottom: Row(children: [
        Expanded(
          flex: 3,
          child: SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: qr == null
                  ? null
                  : () => copyText(context, qr.code, 'Kode QR disalin'),
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Salin kode'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.coffeeDark,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: checkerLine),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () {
                s.createQr(widget.morning);
                snack(context, 'QR absen $label baru dibuat');
              },
              icon: const Icon(Icons.qr_code_2),
              label: Text(qr == null ? 'Buat QR Absen' : 'Buat QR baru'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: riderDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  textStyle:
                      const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
      ]),
      child: Column(children: [
        CCard(
          padding: 18,
          child: Column(children: [
            Text('Absen $label',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            if (qr == null)
              Container(
                width: 220,
                height: 220,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: const Color(0xFFF1E9D8),
                    borderRadius: BorderRadius.circular(16)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.qr_code_2, size: 60, color: AppColors.textBrown),
                  const SizedBox(height: 8),
                  Text(
                      s.qrMorning != null && widget.morning ||
                              s.qrEvening != null && !widget.morning
                          ? 'QR sudah kedaluwarsa.\nBuat QR baru.'
                          : 'Belum ada QR.\nTekan Buat QR Absen.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12)),
                ]),
              )
            else
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: checkerLine, width: 2)),
                child: FakeQr(qr.code, size: 210),
              ),
            const SizedBox(height: 14),
            if (qr != null) ...[
              Text(qr.code,
                  style: const TextStyle(
                      fontSize: 18,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Tag('Berlaku ${_mmss(left)}',
                  color: left.inSeconds < 60 ? checkerRed : checkerGreen,
                  bg: left.inSeconds < 60
                      ? const Color(0xFFFDE7E4)
                      : const Color(0xFFDDF3E7)),
            ],
          ]),
        ),
        const SizedBox(height: 12),
        CCard(
          color: const Color(0xFFFFF0C2),
          child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline, size: 16, color: AppColors.amberDark),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                  'Rider memindai QR ini di menu Rekap dan Absen. Membuat QR baru membuat QR lama tidak berlaku. Jika kamera tidak tersedia, rider bisa mengetik kode di atas.',
                  style: TextStyle(fontSize: 11)),
            ),
          ]),
        ),
      ]),
    );
  }
}
