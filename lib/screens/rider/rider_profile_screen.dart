import 'package:flutter/material.dart';

import '../../core/services/staff_logout.dart';
import '../../core/theme/app_colors.dart';
import '../../models/rider_state.dart';
import '../../widgets/profile_photo.dart';
import '../../widgets/sheets.dart';
import 'rider_widgets.dart';

/// Akun Rider: profil, statistik, ubah profil, notifikasi, bantuan, keluar.
class RiderProfileScreen extends StatelessWidget {
  const RiderProfileScreen({super.key});

  void _edit(BuildContext context) {
    final s = RiderState.instance;
    final n = TextEditingController(text: s.name);
    final p = TextEditingController(text: s.phone);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 18, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Ubah Profil',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          TextField(
              controller: n,
              decoration: const InputDecoration(
                  labelText: 'Nama', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(
              controller: p,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  labelText: 'No. HP', border: OutlineInputBorder())),
          const SizedBox(height: 14),
          RiderButton('Simpan', onTap: () {
            if (n.text.trim().isEmpty) {
              snack(ctx, 'Nama tidak boleh kosong');
              return;
            }
            s.update(() {
              s.name = n.text.trim();
              s.phone = p.text.trim();
            });
            Navigator.pop(ctx);
            snack(context, 'Profil disimpan');
          }),
        ]),
      ),
    );
  }

  Widget _row(IconData i, String t, String? sub, VoidCallback onTap,
      {Widget? trailing, Color? color}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: const Color(0xFFFBEBD0),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(i, size: 18, color: color ?? AppColors.amberDark)),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t,
                  style: TextStyle(fontWeight: FontWeight.w800, color: color)),
              if (sub != null) Text(sub, style: const TextStyle(fontSize: 12)),
            ]),
          ),
          trailing ?? const Icon(Icons.chevron_right, size: 20),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RiderState.instance,
      builder: (context, _) {
        final s = RiderState.instance;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Profil Saya',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Row(children: [
              PhotoAvatar(
                bytes: s.photo,
                letter: s.name.isEmpty ? '?' : s.name[0].toUpperCase(),
                size: 56,
                color: AppColors.yellow,
                showEditBadge: true,
                onTap: () => changeProfilePhoto(context,
                    current: s.photo, onChanged: s.setPhoto),
              ),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${s.name} (${s.cart})',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
                Text(s.phone, style: const TextStyle(fontSize: 12)),
              ]),
            ]),
            const SizedBox(height: 14),
            RiderCard(
              child: Row(children: [
                for (final e in [
                  (
                    s.points.toString().replaceAllMapped(
                        RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.'),
                    'Poin Bulanan'
                  ),
                  ('24', 'Penjualan'),
                  ('6', 'Kuy Bareng!'),
                ])
                  Expanded(
                    child: Column(children: [
                      Text(e.$1,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      Text(e.$2, style: const TextStyle(fontSize: 12)),
                    ]),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
            RiderCard(
              color: const Color(0xFFFFF0C2),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('250 poin lagi ke Target bulanan',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                            value: (s.points / 1500).clamp(0, 1),
                            minHeight: 8,
                            color: AppColors.amber,
                            backgroundColor: Colors.white)),
                  ]),
            ),
            const SizedBox(height: 14),
            const Text('AKUN',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.amber)),
            const SizedBox(height: 6),
            RiderCard(
              padding: 0,
              child: Column(children: [
                _row(Icons.person_outline, 'Ubah Profil',
                    'Nama, nomor HP, kata sandi', () => _edit(context)),
                _row(
                    Icons.notifications_none,
                    'Notifikasi Pesanan',
                    'Status antar & Kuy Bareng!',
                    () => s.toggleNotif(!s.notifOn),
                    trailing: Switch(
                        value: s.notifOn,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.green,
                        onChanged: s.toggleNotif)),
              ]),
            ),
            const SizedBox(height: 14),
            const Text('LAINNYA',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.amber)),
            const SizedBox(height: 6),
            RiderCard(
              padding: 0,
              child: Column(children: [
                _row(Icons.chat_bubble_outline, 'Bantuan', null,
                    () => showHelpSheet(context)),
                _row(Icons.logout, 'Keluar', null, () {
                  StaffLogout.run(
                    context,
                    resetTab: () => riderTab.value = 0,
                  );
                }, color: AppColors.danger, trailing: const SizedBox.shrink()),
              ]),
            ),
          ]),
        );
      },
    );
  }
}
