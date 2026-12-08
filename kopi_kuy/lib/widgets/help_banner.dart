import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'sheets.dart';

/// Kartu oranye "Butuh Bantuan?" (dipakai di QRIS dan Status Pembayaran).
class HelpBanner extends StatelessWidget {
  const HelpBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final f = GoogleFonts.plusJakartaSans();
    return GestureDetector(
      onTap: () => showHelpSheet(context),
      child: Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFCB44E),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
                color: Color(0xFFFFF6EC), shape: BoxShape.circle),
            child: const Icon(Icons.support_agent, color: Color(0xFF8A4A12)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Butuh Bantuan?',
                    style: f.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF8A4A12))),
                Text(
                    'Tim kami siap membantu jika ada kendala dalam transaksi Anda.',
                    style: f.copyWith(
                        fontSize: 12, color: const Color(0xFF6B3E10))),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Color(0xFF8A4A12)),
          const SizedBox(width: 6),
        ],
      ),
    ));
  }
}
