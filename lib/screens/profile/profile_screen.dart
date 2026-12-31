import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/services/staff_logout.dart';
import '../../core/theme/app_colors.dart';
import '../../models/cart.dart';
import '../../models/user.dart';
import '../../widgets/profile_photo.dart';
import '../../widgets/sheets.dart';

/// Profil Saya: kepala kuning, statistik, progres member, menu akun.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notif = true;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
        listenable: Listenable.merge([UserProfile.instance, Cart.instance]),
        builder: (context, _) => Scaffold(
              backgroundColor: AppColors.yellow,
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          height: 270,
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFFFE600),
                                Color(0xFFD6BD0E),
                                Color(0xFFB59C16)
                              ],
                            ),
                            borderRadius: BorderRadius.vertical(
                                bottom: Radius.circular(36)),
                          ),
                          padding: EdgeInsets.fromLTRB(24,
                              MediaQuery.of(context).padding.top + 38, 20, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Profil Saya',
                                      style: TextStyle(
                                          color: AppColors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w800)),
                                  GestureDetector(
                                    onTap: () => showSettingsSheet(context),
                                    child: Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                          color: const Color(0x33FFFFFF),
                                          borderRadius:
                                              BorderRadius.circular(13)),
                                      child: const Icon(Icons.settings_outlined,
                                          color: AppColors.white),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      PhotoAvatar(
                                        bytes: UserProfile.instance.photo,
                                        letter: UserProfile.instance.initial,
                                        size: 74,
                                        borderColor: AppColors.white,
                                        onTap: () => changeProfilePhoto(context,
                                            current: UserProfile.instance.photo,
                                            onChanged:
                                                UserProfile.instance.setPhoto),
                                      ),
                                      Positioned(
                                        right: -2,
                                        bottom: -2,
                                        child: GestureDetector(
                                          onTap: () => changeProfilePhoto(
                                              context,
                                              current:
                                                  UserProfile.instance.photo,
                                              onChanged: UserProfile
                                                  .instance.setPhoto),
                                          child: Container(
                                            width: 26,
                                            height: 26,
                                            decoration: const BoxDecoration(
                                                color: AppColors.white,
                                                shape: BoxShape.circle),
                                            child: const Icon(
                                                Icons.photo_camera,
                                                size: 14,
                                                color: AppColors.amber),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 16),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(UserProfile.instance.name,
                                          style: TextStyle(
                                              color: AppColors.white,
                                              fontSize: 24,
                                              fontWeight: FontWeight.w800)),
                                      Text(UserProfile.instance.phone,
                                          style: TextStyle(
                                              color: AppColors.coffeeDark,
                                              fontSize: 15)),
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 5),
                                        decoration: BoxDecoration(
                                            color: const Color(0xFFF2B26B),
                                            borderRadius:
                                                BorderRadius.circular(16)),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.star_border,
                                                size: 16,
                                                color: AppColors.coffeeDark),
                                            SizedBox(width: 5),
                                            Text('Member Gold',
                                                style: TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w800,
                                                    color:
                                                        AppColors.coffeeDark)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Kartu statistik menggantung di bawah kepala
                        Positioned(
                          left: 24,
                          right: 24,
                          bottom: -52,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(26),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x26000000),
                                    blurRadius: 16,
                                    offset: Offset(0, 6))
                              ],
                            ),
                            child: Row(
                              children: [
                                _Stat(UserProfile.instance.pointsText,
                                    'Poin Setia', AppColors.amberDark),
                                _Divider(),
                                _Stat('24', 'Pesanan', AppColors.coffeeDark),
                                _Divider(),
                                _Stat('6', 'Kuy Bareng!', AppColors.coffeeDark),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 68),
                    // Progres member
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
                      decoration: BoxDecoration(
                          color: const Color(0xFFFCF0DC),
                          borderRadius: BorderRadius.circular(20)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('250 poin lagi ke Member Platinum',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF8A4A12))),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: const LinearProgressIndicator(
                              value: 0.73,
                              minHeight: 8,
                              backgroundColor: AppColors.white,
                              color: Color(0xFFFCE11C),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _sectionLabel('AKUN'),
                    _group([
                      _row(Icons.person_outline, 'Ubah Profil',
                          'Nama, nomor HP, kata sandi',
                          onTap: () => Navigator.pushNamed(
                              context, AppRoutes.editProfile)),
                      _row(Icons.location_on_outlined, 'Titik Antar Tersimpan',
                          '${Cart.instance.pointName}, Kantin Fakultas +1',
                          onTap: () => showDeliveryPointSheet(context)),
                      _row(Icons.notifications_none, 'Notifikasi Pesanan',
                          'Status antar & Kuy Bareng!',
                          trailing: Switch(
                            value: _notif,
                            onChanged: (v) => setState(() => _notif = v),
                            activeColor: AppColors.white,
                            activeTrackColor: AppColors.green,
                          ),
                          last: true),
                    ]),
                    const SizedBox(height: 18),
                    _sectionLabel('LAINNYA'),
                    _group([
                      _row(Icons.chat_bubble_outline, 'Bantuan', null,
                          onTap: () => showHelpSheet(context)),
                      _row(Icons.logout, 'Keluar', null,
                          danger: true, last: true, onTap: () {
                        StaffLogout.run(
                          context,
                          resetTab: () {},
                          isStaff: false,
                        );
                      }),
                    ]),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ));
  }

  Widget _sectionLabel(String t) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(30, 0, 24, 8),
          child: Text(t,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: Color(0xFF8B6B55))),
        ),
      );

  Widget _group(List<Widget> rows) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFFFF1C2)),
        ),
        child: Column(children: rows),
      );

  Widget _row(IconData icon, String title, String? subtitle,
      {Widget? trailing,
      bool danger = false,
      bool last = false,
      VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: Color(0xFFF3E6CC))),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: danger ? AppColors.dangerBg : const Color(0xFFFCF0DC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon,
                  size: 20,
                  color: danger ? AppColors.danger : AppColors.amberDark),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: danger
                              ? AppColors.danger
                              : AppColors.coffeeDark)),
                  if (subtitle != null)
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textBrown)),
                ],
              ),
            ),
            trailing ??
                (danger
                    ? const SizedBox()
                    : const Icon(Icons.chevron_right,
                        color: AppColors.textBrown)),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.color);
  final String value, label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label,
                style:
                    const TextStyle(fontSize: 13, color: AppColors.textBrown)),
          ],
        ),
      );
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 44, color: const Color(0xFFF0E2C8));
}
