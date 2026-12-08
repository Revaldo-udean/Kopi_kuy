import 'package:flutter/material.dart';

import 'rider_history_screen.dart';
import 'rider_home_screen.dart';
import 'rider_profile_screen.dart';
import 'rider_widgets.dart';
import 'rekap_screen.dart';

/// Kerangka utama Rider/Petugas: 4 tab (Beranda, Riwayat, Rekap dan Absen, Akun).
class RiderShell extends StatelessWidget {
  const RiderShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: riderTab,
      builder: (context, i, _) => RiderScaffold(
        navIndex: i,
        scroll: false,
        child: IndexedStack(
          index: i,
          children: const [
            RiderHomeScreen(),
            RiderHistoryScreen(),
            RekapScreen(),
            RiderProfileScreen(),
          ],
        ),
      ),
    );
  }
}
