import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/master_state.dart';
export '../checker/checker_widgets.dart'
    show CCard, Tag, CartBadge, checkerGreen, checkerRed, checkerLine;

/// Tab aktif master: 0 Beranda, 1 Stok, 2 Riwayat, 3 Akun.
final ValueNotifier<int> masterTab = ValueNotifier<int>(0);
const String masterRoute = '/master';
const Color masterDark = Color(0xFF1A1411);
const Color masterCream = Color(0xFFFBF5E9);

/// Kembali ke kerangka master dan buka tab [i].
void goMasterTab(BuildContext context, int i) {
  masterTab.value = i;
  Navigator.popUntil(context, (r) => r.settings.name == masterRoute || r.isFirst);
}

/// Kepala kuning master. [home] = sapaan + avatar; selain itu judul (+ tombol kembali).
class MasterHeader extends StatelessWidget {
  const MasterHeader(
      {super.key,
      this.title,
      this.subtitle,
      this.back = false,
      this.badge = false,
      this.home = false});
  final String? title, subtitle;
  final bool back, badge, home;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.yellow,
      padding: EdgeInsets.fromLTRB(
          18, MediaQuery.of(context).padding.top + 12, 18, 16),
      child: Row(children: [
        if (back) ...[
          GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: const Color(0xFFFFE27A),
                  borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.chevron_left, size: 26),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title ?? '',
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.coffeeDark)),
            if (subtitle != null)
              Text(subtitle!,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.coffeeDark)),
          ]),
        ),
        if (badge)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: masterDark, borderRadius: BorderRadius.circular(10)),
            child: const Text('Master',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800)),
          ),
      ]),
    );
  }
}

/// Layar dalam master: kepala + isi + (opsional) bilah aksi bawah.
class MasterPage extends StatelessWidget {
  const MasterPage(
      {super.key,
      required this.title,
      this.subtitle,
      required this.child,
      this.bottom,
      this.back = true,
      this.badge = false,
      this.tab = 1,
      this.nav = true});
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? bottom;
  final bool back, badge, nav;
  final int tab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      resizeToAvoidBottomInset: true,
      body: Column(children: [
        MasterHeader(title: title, subtitle: subtitle, back: back, badge: badge),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
                color: masterCream,
                borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: child),
            ),
          ),
        ),
        if (bottom != null)
          Container(
            color: masterCream,
            padding: EdgeInsets.fromLTRB(16, 10, 16,
                MediaQuery.of(context).padding.bottom + 12),
            child: bottom,
          ),
      ]),
      bottomNavigationBar: (nav && bottom == null)
          ? MasterNav(index: tab, onTap: (i) => goMasterTab(context, i))
          : null,
    );
  }
}

class MasterNav extends StatelessWidget {
  const MasterNav({super.key, required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.home_outlined, 'Beranda'),
    (Icons.inventory_2_outlined, 'Stok'),
    (Icons.history, 'Riwayat'),
    (Icons.person_outline, 'Akun'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.white, boxShadow: [
        BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, -2))
      ]),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 26,
                        decoration: BoxDecoration(
                            color: index == i
                                ? AppColors.yellow
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(13)),
                        child: Icon(_items[i].$1,
                            size: 20,
                            color: index == i
                                ? AppColors.coffeeDark
                                : AppColors.textBrown),
                      ),
                      const SizedBox(height: 2),
                      Text(_items[i].$2,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  index == i ? FontWeight.w800 : FontWeight.w500,
                              color: index == i
                                  ? AppColors.coffeeDark
                                  : AppColors.textBrown)),
                    ],
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Tombol besar master (gelap atau garis tepi).
class MasterButton extends StatelessWidget {
  const MasterButton(this.label, {super.key, required this.onTap, this.outline = false, this.height = 52});
  final String label;
  final VoidCallback? onTap;
  final bool outline;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: outline
          ? OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                  foregroundColor: masterDark,
                  backgroundColor: AppColors.white,
                  side: const BorderSide(color: Color(0xFFE2D5BB), width: 1.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  textStyle:
                      const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              child: Text(label))
          : ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                  backgroundColor: masterDark,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFE7E1D4),
                  disabledForegroundColor: const Color(0xFFA89F90),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  textStyle:
                      const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              child: Text(label)),
    );
  }
}

/// Teks status gerobak untuk daftar (Diverifikasi Andi 17.20 · selisih 1 cup).
String masterCartSub(MasterCart c) {
  if (c.status == 'pending') return 'Absen sore ${c.absenTime} · menunggu checker';
  if (c.status == 'edited') return 'Diedit master ${c.time} · sisa ${c.back} cup';
  return 'Diverifikasi ${c.verifier} ${c.time} · ${c.gap > 0 ? 'selisih ${c.gap} cup' : 'sisa ${c.back} cup'}';
}
