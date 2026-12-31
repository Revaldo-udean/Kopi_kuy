import 'package:flutter/material.dart';

import '../../models/nav_state.dart';
import '../../services/catalog_service.dart';
import '../../widgets/bottom_nav.dart';
import '../history/history_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../tracking/chat_list_screen.dart';

/// Kerangka utama setelah login: 4 tab di bawah (Beranda, Riwayat, Obrolan, Akun).
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _previousTab = mainTab.value;

  @override
  void initState() {
    super.initState();
    mainTab.addListener(_handleTabChange);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && mainTab.value == 0) {
        _refreshCatalog();
      }
    });
  }

  void _refreshCatalog() {
    sharedCatalogState.refresh();
  }

  void _handleTabChange() {
    final currentTab = mainTab.value;
    final enteredHome = currentTab == 0 && _previousTab != 0;
    _previousTab = currentTab;

    if (mounted && enteredHome) {
      _refreshCatalog();
    }
  }

  @override
  void dispose() {
    mainTab.removeListener(_handleTabChange);
    super.dispose();
  }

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
