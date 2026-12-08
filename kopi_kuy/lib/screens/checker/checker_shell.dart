import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'checker_home_screen.dart';
import 'checker_profile_screen.dart';
import 'checker_widgets.dart';
import 'database_screen.dart';
import 'verifikasi_screens.dart';

/// Kerangka utama Checker: 4 tab (Beranda, Verifikasi, Database, Akun).
class CheckerShell extends StatelessWidget {
  const CheckerShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: checkerTab,
      builder: (context, i, _) => Scaffold(
        backgroundColor: AppColors.yellow,
        body: IndexedStack(
          index: i,
          children: const [
            CheckerHomeScreen(),
            VerifikasiTab(),
            DatabaseScreen(),
            CheckerProfileScreen(),
          ],
        ),
        bottomNavigationBar:
            CheckerNav(index: i, onTap: (v) => checkerTab.value = v),
      ),
    );
  }
}
