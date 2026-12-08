import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'master_history_screen.dart';
import 'master_home_screen.dart';
import 'master_profile_screen.dart';
import 'master_stock_screen.dart';
import 'master_widgets.dart';

/// Kerangka utama Akun Master: 4 tab (Beranda, Stok, Riwayat, Akun).
class MasterShell extends StatelessWidget {
  const MasterShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: masterTab,
      builder: (context, i, _) => Scaffold(
        backgroundColor: AppColors.yellow,
        body: IndexedStack(
          index: i,
          children: const [
            MasterHomeScreen(),
            MasterStockScreen(),
            MasterHistoryScreen(),
            MasterProfileScreen(),
          ],
        ),
        bottomNavigationBar:
            MasterNav(index: i, onTap: (v) => masterTab.value = v),
      ),
    );
  }
}
