import 'package:flutter/material.dart';

import '../../core/services/staff_logout.dart';
import '../../core/theme/app_colors.dart';
import '../../models/master_state.dart';
import '../../widgets/profile_photo.dart';
import '../../widgets/sheets.dart';
import '../checker/checker_widgets.dart' show RiderCard, RiderButton;
import 'master_widgets.dart' show masterTab;

/// Akun Master (Dimas): profil, ubah profil, notifikasi, bantuan, keluar.
class MasterProfileScreen extends StatelessWidget {
  const MasterProfileScreen({super.key});

  void _edit(BuildContext context) {
    final s = MasterState.instance;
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
              if (sub != null) Text(sub, style: const TextStyle(fontSize: 10)),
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
      listenable: MasterState.instance,
      builder: (context, _) {
        final s = MasterState.instance;
        return Container(
          color: AppColors.yellow,
          child: SingleChildScrollView(
            child: Column(children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                    18, MediaQuery.of(context).padding.top + 16, 18, 26),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFF7F0DD), Color(0xFFD9D2BD)]),
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(36)),
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Profil Saya',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 14),
                      Row(children: [
                        PhotoAvatar(
                          bytes: s.photo,
                          letter:
                              s.name.isEmpty ? '?' : s.name[0].toUpperCase(),
                          size: 60,
                          color: const Color(0xFFD9B311),
                          showEditBadge: true,
                          onTap: () => changeProfilePhoto(context,
                              current: s.photo, onChanged: s.setPhoto),
                        ),
                        const SizedBox(width: 14),
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.name,
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800)),
                              Text(s.phone,
                                  style: const TextStyle(fontSize: 12)),
                            ]),
                      ]),
                    ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('AKUN',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.amberDark)),
                      const SizedBox(height: 6),
                      RiderCard(
                        padding: 0,
                        child: Column(children: [
                          _row(
                              Icons.person_outline,
                              'Ubah Profil',
                              'Nama, nomor HP, kata sandi',
                              () => _edit(context)),
                          _row(
                              Icons.notifications_none,
                              'Notifikasi Pesanan',
                              'Status antar & Kuy Bareng!',
                              () => s.update(() => s.notifOn = !s.notifOn),
                              trailing: Switch(
                                  value: s.notifOn,
                                  activeThumbColor: Colors.white,
                                  activeTrackColor: AppColors.green,
                                  onChanged: (v) =>
                                      s.update(() => s.notifOn = v))),
                        ]),
                      ),
                      const SizedBox(height: 20),
                      const Text('LAINNYA',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.amberDark)),
                      const SizedBox(height: 6),
                      RiderCard(
                        padding: 0,
                        child: Column(children: [
                          _row(Icons.chat_bubble_outline, 'Bantuan', null,
                              () => showHelpSheet(context)),
                          _row(Icons.logout, 'Keluar', null, () {
                            StaffLogout.run(
                              context,
                              resetTab: () => masterTab.value = 0,
                            );
                          },
                              color: AppColors.danger,
                              trailing: const SizedBox.shrink()),
                        ]),
                      ),
                    ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}
