import 'package:flutter/material.dart';

import '../../models/nav_state.dart';
import '../../widgets/bottom_nav.dart';
import '../history/history_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../tracking/chat_list_screen.dart';

/// Kerangka utama setelah login: 4 tab di bawah (Beranda, Riwayat, Obrolan, Akun).
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: mainTab,
      builder: (context, index, _) => Scaffold(
        body: IndexedStack(
          index: index,
          children: const [
            HomeScreen(),
            HistoryScreen(),
            ChatListScreen(),
            ProfileScreen(),
          ],
        ),
        bottomNavigationBar:
            BottomNavBar(index: index, onTap: (i) => mainTab.value = i),
      ),
    );
  }
}
