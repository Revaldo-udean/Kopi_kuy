import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/flow_header.dart';

/// Tab Obrolan: daftar percakapan.
class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget tile(Widget avatar, String title, String sub, String time, String route) {
      return GestureDetector(
        onTap: () => Navigator.pushNamed(context, route),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 3))
            ],
          ),
          child: Row(
            children: [
              avatar,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.coffeeDark)),
                    Text(sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textBrown)),
                  ],
                ),
              ),
              Text(time,
                  style: const TextStyle(fontSize: 12, color: AppColors.textBrown)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.headerBg,
            padding: EdgeInsets.fromLTRB(
                24, MediaQuery.of(context).padding.top + 16, 24, 16),
            child: const Text('Obrolan',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.coffeeDark)),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                tile(
                    const InitialAvatar('BD',
                        color: AppColors.coffeeDark, size: 48, square: true),
                    'Bang Dayat',
                    'Mohon tunggu sebentar ya kak',
                    '09.34',
                    AppRoutes.chat),
                tile(
                    const InitialAvatar('KB', color: AppColors.amber, size: 48, square: true),
                    'Ruang KUY7Q2',
                    'Lutfi: Siap, aku sudah pilih menu',
                    'Kemarin',
                    AppRoutes.room),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
