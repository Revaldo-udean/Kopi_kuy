import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/master_state.dart';
import '../../widgets/profile_photo.dart';
import 'master_widgets.dart';

/// Beranda Akun Master: progres verifikasi sore, menu, ringkasan, aktivitas.
class MasterHomeScreen extends StatelessWidget {
  const MasterHomeScreen({super.key});

  Widget _menuCard(IconData icon, String title, String? tag, String? sub,
      VoidCallback onTap, {bool big = false}) {
    return CCard(
      onTap: onTap,
      padding: 14,
      border: big ? masterDark : null,
      child: big
          ? Row(children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                    color: AppColors.yellow,
                    borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, size: 28, color: AppColors.coffeeDark),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Align(
                      alignment: Alignment.centerRight,
                      child: tag == null
                          ? const SizedBox(height: 18)
                          : Tag(tag,
                              color: checkerGreen, bg: AppColors.greenBg)),
                  Text(title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  Text(sub ?? '',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textBrown)),
                ]),
              ),
              const Icon(Icons.chevron_right),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                      color: const Color(0xFFFBEBD0),
                      borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, size: 18, color: AppColors.amberDark),
                ),
                const Spacer(),
                if (tag != null)
                  Text(tag,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amberDark)),
              ]),
              const SizedBox(height: 12),
              Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800)),
            ]),
    );
  }

  Widget _stat(String v, String l, {Color? color}) => Expanded(
        child: Column(children: [
          Text(v,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(l,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.textBrown)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MasterState.instance,
      builder: (context, _) {
        final s = MasterState.instance;
        return Column(children: [
          Container(
            width: double.infinity,
            color: AppColors.yellow,
            padding: EdgeInsets.fromLTRB(
                18, MediaQuery.of(context).padding.top + 12, 18, 16),
            child: Row(children: [
              PhotoAvatar(
                bytes: s.photo,
                letter: s.name.isEmpty ? '?' : s.name[0].toUpperCase(),
                size: 44,
                color: AppColors.coffeeDark,
                onTap: () => masterTab.value = 3,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Halo, ${s.name}',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  Container(
                    margin: const EdgeInsets.only(top: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: masterDark,
                        borderRadius: BorderRadius.circular(8)),
                    child: const Text('Akun Master · Pemilik',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
              GestureDetector(
                onTap: () => _notif(context),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                      color: const Color(0xFFFFE27A),
                      borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.notifications_none, size: 22),
                ),
              ),
            ]),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                  color: masterCream,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(22)),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: masterDark,
                          borderRadius: BorderRadius.circular(18)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Expanded(
                            child: Text('Verifikasi absen sore hari ini',
                                style: TextStyle(
                                    color: Color(0xFFD9CDB8), fontSize: 12)),
                          ),
                          Text(MasterState.today,
                              style: const TextStyle(
                                  color: Color(0xFFD9CDB8), fontSize: 12)),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                            '${s.doneCount} dari ${s.carts.length} gerobak selesai',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: s.doneCount / s.carts.length,
                            minHeight: 8,
                            backgroundColor: const Color(0xFF3A302A),
                            valueColor: const AlwaysStoppedAnimation(
                                AppColors.yellow),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 18),
                    const Text('Menu',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    _menuCard(Icons.inventory_2_outlined, 'Pengelolaan Stok',
                        '${s.editableCount} bisa diedit',
                        'Koreksi sisa stok setelah verifikasi sore',
                        () => masterTab.value = 1,
                        big: true),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: _menuCard(Icons.history, 'Riwayat',
                            '${s.historyToday} hari ini', null,
                            () => masterTab.value = 2),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _menuCard(Icons.person_outline, 'Akun Saya', null,
                            null, () => masterTab.value = 3),
                      ),
                    ]),
                    const SizedBox(height: 18),
                    const Text('Ringkasan sore ini',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    CCard(
                      padding: 14,
                      child: Row(children: [
                        _stat('${s.backTotal} cup', 'kembali gudang'),
                        _stat('${s.gapTotal} cup', 'selisih',
                            color: s.gapTotal > 0 ? checkerRed : null),
                        _stat('${s.editedToday}', 'diedit master'),
                      ]),
                    ),
                    const SizedBox(height: 18),
                    const Text('Aktivitas terakhir',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    CCard(
                      padding: 0,
                      child: Column(children: [
                        for (var i = 0;
                            i < s.activities.length && i < 3;
                            i++) ...[
                          if (i > 0)
                            const Divider(height: 1, color: checkerLine),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                    color: s.activities[i].$3
                                        ? const Color(0xFFFBEBD0)
                                        : AppColors.greenBg,
                                    shape: BoxShape.circle),
                                child: Icon(
                                    s.activities[i].$3
                                        ? Icons.edit_outlined
                                        : Icons.check,
                                    size: 17,
                                    color: s.activities[i].$3
                                        ? AppColors.amberDark
                                        : checkerGreen),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Text(s.activities[i].$1,
                                      style: const TextStyle(fontSize: 13))),
                              Text(s.activities[i].$2,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textBrown)),
                            ]),
                          ),
                        ],
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ]);
      },
    );
  }

  void _notif(BuildContext context) {
    final s = MasterState.instance;
    final pending = s.carts.where((c) => c.status == 'pending').toList();
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Notifikasi',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              if (pending.isEmpty)
                const Text('Semua verifikasi sore sudah selesai.'),
              for (final c in pending)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Text(
                      'Gerobak ${c.no} (${c.rider}) belum diverifikasi checker.'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
