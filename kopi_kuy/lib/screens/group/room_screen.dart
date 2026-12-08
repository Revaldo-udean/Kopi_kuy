import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/flow_header.dart';

/// Ruang Kuy Bareng!: kode ruang + daftar anggota.
class RoomScreen extends StatelessWidget {
  const RoomScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF6A4A12), Color(0xFFC49A14), AppColors.yellow],
              stops: [0, 0.25, 0.5]),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child:
                          const Icon(Icons.arrow_back, color: AppColors.white),
                    ),
                    const SizedBox(width: 14),
                    const Text('Ruang Kuy Bareng!',
                        style: TextStyle(
                            color: AppColors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Kode ruang',
                              style: TextStyle(
                                  color: Color(0xCCFFFFFF), fontSize: 13)),
                          SizedBox(height: 2),
                          Text('KUY7Q2',
                              style: TextStyle(
                                  color: AppColors.white,
                                  fontSize: 34,
                                  letterSpacing: 3,
                                  fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                    _roundIcon(Icons.copy_outlined, const Color(0x33FFFFFF),
                        () => _copy(context, 'KUY7Q2', 'Kode ruang disalin')),
                    const SizedBox(width: 10),
                    _roundIcon(Icons.share_outlined, AppColors.amber,
                        () => _copy(
                            context,
                            'Yuk gabung Kuy Bareng! Pakai kode ruang KUY7Q2 di aplikasi Kopi Kuy.',
                            'Ajakan disalin, tempel ke chat temanmu')),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      Icon(Icons.location_on_outlined,
                          size: 15, color: Color(0xDDFFFFFF)),
                      SizedBox(width: 4),
                      Text('Lobi Gedung B · Riders 503',
                          style: TextStyle(
                              color: Color(0xDDFFFFFF), fontSize: 13)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x26000000),
                                blurRadius: 14,
                                offset: Offset(0, 5))
                          ],
                        ),
                        child: Column(
                          children: [
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Anggota',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.coffeeDark)),
                                Text('4 / 10 orang',
                                    style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textBrown)),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _member(
                                'R',
                                'Raehan (kamu)',
                                'Kopi Susu Gula Aren x1',
                                AppColors.amber,
                                'Siap',
                                true),
                            _member('F', 'Faiz', 'Es Kopi Kuy x2',
                                const Color(0xFF5A3522), 'Siap', true),
                            _member('V', 'Revaldo', 'Sedang memilih menu...',
                                AppColors.green, 'Memilih', false),
                            _member(
                                'L',
                                'Lutfi',
                                'Cokelat Dingin x1, Teh Hijau Susu x1',
                                const Color(0xFF6B4FC8),
                                'Siap',
                                true),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                            color: AppColors.dangerBg,
                            borderRadius: BorderRadius.circular(16)),
                        child: const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded,
                                color: AppColors.danger, size: 20),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                  'Teh Jeruk Bali habis. Anggota yang memilihnya diminta memilih ulang.',
                                  style: TextStyle(
                                      fontSize: 13, color: AppColors.danger)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: ElevatedButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.menu),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.white,
                          foregroundColor: AppColors.coffeeDark,
                          minimumSize: const Size.fromHeight(56),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                          padding: EdgeInsets.zero,
                          textStyle: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        child: const Text('Pilih Menuku'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 6,
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.split),
                        icon: const Icon(Icons.lock_outline, size: 18),
                        label: const Text('Kunci dan Hitung'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.coffeeDark,
                          foregroundColor: AppColors.white,
                          minimumSize: const Size.fromHeight(56),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                          textStyle: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context, String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Widget _roundIcon(IconData i, Color bg, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration:
              BoxDecoration(color: bg, borderRadius: BorderRadius.circular(13)),
          child: Icon(i, color: AppColors.white, size: 20),
        ),
      );

  Widget _member(String letter, String name, String sub, Color color,
      String status, bool ready) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          InitialAvatar(letter, color: color, size: 44, square: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coffeeDark)),
                Text(sub,
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.textBrown)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
                color:
                    ready ? const Color(0xFFFCEBC9) : const Color(0xFFEFE8DC),
                borderRadius: BorderRadius.circular(14)),
            child: Text(status,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: ready ? AppColors.amberDark : AppColors.textBrown)),
          ),
        ],
      ),
    );
  }
}
