import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/checker_state.dart';
import '../../widgets/menu_photo.dart';
import '../../widgets/profile_photo.dart';
import '../rider/rider_widgets.dart';

export '../rider/rider_widgets.dart'
    show
        RiderCard,
        RiderButton,
        RiderSoftButton,
        showRiderSuccess,
        fmt,
        riderPanel,
        riderDark,
        riderTeal,
        riderCard;

/// Tab aktif checker: 0 Beranda, 1 Verifikasi, 2 Database, 3 Akun.
final ValueNotifier<int> checkerTab = ValueNotifier<int>(0);
const String checkerRoute = '/checker';
const Color checkerGreen = Color(0xFF1F9D63);
const Color checkerRed = Color(0xFFE5342F);
const Color checkerLine = Color(0xFFE8DECB);

void goCheckerTab(BuildContext context, int i) {
  checkerTab.value = i;
  Navigator.popUntil(
      context, (r) => r.settings.name == checkerRoute || r.isFirst);
}

String rp(int v) => fmt(v).replaceFirst('Rp.', 'Rp');

/// Kepala kuning checker. Dengan [title] jadi kepala layar dalam (tombol kembali).
class CheckerHeader extends StatelessWidget {
  const CheckerHeader(
      {super.key,
      this.title,
      this.subtitle,
      this.back = false,
      this.home = false});
  final String? title, subtitle;
  final bool back;
  final bool home;

  @override
  Widget build(BuildContext context) {
    final s = CheckerState.instance;
    return ListenableBuilder(
      listenable: CheckerState.instance,
      builder: (context, _) => Container(
          width: double.infinity,
          color: AppColors.yellow,
          padding: EdgeInsets.fromLTRB(
              14, MediaQuery.of(context).padding.top + 10, 14, 14),
          child: Row(children: [
            if (back) ...[
              GestureDetector(
                onTap: () => Navigator.maybePop(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                      color: const Color(0xFFFFE27A),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.chevron_left, size: 26),
                ),
              ),
              const SizedBox(width: 12),
            ],
            if (home) ...[
              PhotoAvatar(
                bytes: s.photo,
                letter: s.name.isEmpty ? '?' : s.name[0],
                size: 36,
                color: AppColors.coffeeDark,
                onTap: () => goCheckerTab(context, 3),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(home ? 'Halo, ${s.name}!' : (title ?? ''),
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.coffeeDark)),
                    if (home)
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                            color: const Color(0xFFFFE27A),
                            borderRadius: BorderRadius.circular(8)),
                        child: Text(
                            s.assignedWarehouseCode == null
                                ? 'Checker · Gudang belum terverifikasi'
                                : 'Checker · ${s.assignedWarehouseCode}',
                            style: TextStyle(
                                fontSize: 10, fontWeight: FontWeight.w600)),
                      )
                    else if (subtitle != null)
                      Text(subtitle!,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.coffeeDark)),
                  ]),
            ),
            if (home)
              GestureDetector(
                onTap: () => showCheckerAlerts(context),
                child: Stack(clipBehavior: Clip.none, children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.notifications_none, size: 22),
                  ),
                  if (s.totalPending > 0)
                    Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                                color: checkerRed, shape: BoxShape.circle))),
                ]),
              ),
          ])),
    );
  }
}

/// Panel krem membulat di bawah kepala.
class CheckerPanel extends StatelessWidget {
  const CheckerPanel({super.key, required this.child, this.scroll = true});
  final Widget child;
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
            color: Color(0xFFFBF5E9),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          child: scroll
              ? SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
                  child: child)
              : child,
        ),
      ),
    );
  }
}

/// Layar dalam checker: kepala + isi + (opsional) bilah aksi bawah + menu bawah.
class CheckerPage extends StatelessWidget {
  const CheckerPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.bottom,
    this.tab = 1,
  });
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? bottom;
  final int tab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Column(children: [
        CheckerHeader(title: title, subtitle: subtitle, back: true),
        CheckerPanel(child: child),
        if (bottom != null)
          Container(
            color: const Color(0xFFFBF5E9),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: bottom,
          ),
      ]),
      bottomNavigationBar:
          CheckerNav(index: tab, onTap: (i) => goCheckerTab(context, i)),
    );
  }
}

class CheckerNav extends StatelessWidget {
  const CheckerNav({super.key, required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.home_outlined, 'Beranda'),
    (Icons.check, 'Verifikasi'),
    (Icons.storage_outlined, 'Database'),
    (Icons.person_outline, 'Akun'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.white, boxShadow: [
        BoxShadow(
            color: Color(0x14000000), blurRadius: 12, offset: Offset(0, -2))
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
                              fontWeight: index == i
                                  ? FontWeight.w800
                                  : FontWeight.w500,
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

/// Kotak kartu putih berbingkai tipis seperti di desain checker.
class CCard extends StatelessWidget {
  const CCard(
      {super.key,
      required this.child,
      this.color = AppColors.white,
      this.padding = 12,
      this.onTap,
      this.border});
  final Widget child;
  final Color color;
  final double padding;
  final VoidCallback? onTap;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border ?? checkerLine)),
        child: child,
      ),
    );
  }
}

/// Lencana kecil berwarna (Stok kurang, Baru, Diubah, ...).
class Tag extends StatelessWidget {
  const Tag(this.text,
      {super.key,
      this.color = AppColors.amberDark,
      this.bg = const Color(0xFFFBEBD0)});
  final String text;
  final Color color, bg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Text(text,
            style: TextStyle(
                fontSize: 10, fontWeight: FontWeight.w700, color: color)),
      );
}

/// Kotak kuning bernomor gerobak.
class CartBadge extends StatelessWidget {
  const CartBadge(this.no, {super.key, this.dark = false, this.grey = false});
  final String no;
  final bool dark, grey;

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: dark
                ? AppColors.coffeeDark
                : (grey ? const Color(0xFFE7E1D4) : AppColors.yellow),
            borderRadius: BorderRadius.circular(10)),
        child: Text(no,
            style: TextStyle(
                fontWeight: FontWeight.w800,
                color: dark
                    ? AppColors.yellow
                    : (grey ? AppColors.textBrown : AppColors.coffeeDark))),
      );
}

/// Tombol Tolak (garis merah) + tombol utama gelap/hijau berdampingan.
class ActionPair extends StatelessWidget {
  const ActionPair(
      {super.key,
      required this.left,
      required this.right,
      required this.onLeft,
      required this.onRight,
      this.leftColor = checkerRed,
      this.rightColor = riderDark});
  final String left, right;
  final VoidCallback onLeft, onRight;
  final Color leftColor, rightColor;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        flex: 2,
        child: SizedBox(
          height: 50,
          child: OutlinedButton(
            onPressed: onLeft,
            style: OutlinedButton.styleFrom(
                foregroundColor: leftColor,
                backgroundColor: AppColors.white,
                side: BorderSide(color: leftColor.withOpacity(0.6)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                textStyle:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            child: Text(left),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        flex: 4,
        child: SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: onRight,
            style: ElevatedButton.styleFrom(
                backgroundColor: rightColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                textStyle:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            child: Text(right),
          ),
        ),
      ),
    ]);
  }
}

/// Baris menu dengan tombol - n + (dipakai Cek Pesanan dan Cek Refill).
class StepperRow extends StatelessWidget {
  const StepperRow({
    super.key,
    required this.name,
    required this.price,
    required this.sub,
    required this.qty,
    required this.onChanged,
    this.max,
    this.warn = false,
  });
  final String name, sub;
  final int price, qty;
  final int? max;
  final bool warn;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData i, VoidCallback? t) => GestureDetector(
          onTap: t,
          child: SizedBox(
              width: 28,
              height: 30,
              child: Icon(i,
                  size: 18, color: t == null ? Colors.black26 : riderDark)),
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: warn ? const Color(0xFFFDEDEA) : AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border:
              Border.all(color: warn ? const Color(0xFFF2B5AE) : checkerLine)),
      child: Row(children: [
        MenuPhoto(name, size: 56),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            Text(rp(price),
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.amberDark)),
            Text(sub,
                style: TextStyle(
                    fontSize: 10,
                    color: warn ? checkerRed : AppColors.textBrown)),
          ]),
        ),
        Container(
          decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: checkerLine)),
          child: Row(children: [
            btn(Icons.remove, qty > 0 ? () => onChanged(qty - 1) : null),
            SizedBox(
                width: 26,
                child: Center(
                    child: Text('$qty',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14)))),
            btn(Icons.add,
                (max == null || qty < max!) ? () => onChanged(qty + 1) : null),
          ]),
        ),
      ]),
    );
  }
}

/// Pop-up sukses (ceklis hijau, judul, keterangan).
Future<void> checkerSuccess(BuildContext context, String title, String sub,
    {VoidCallback? then}) async {
  await showDialog(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
                color: Color(0xFFDDF3E7), shape: BoxShape.circle),
            child: const Icon(Icons.check, color: checkerGreen, size: 26),
          ),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(sub,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.textBrown)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                  backgroundColor: riderDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              child: const Text('OK'),
            ),
          ),
        ]),
      ),
    ),
  );
  then?.call();
}

/// Daftar peringatan/tugas (lonceng di Beranda).
void showCheckerAlerts(BuildContext context) {
  final s = CheckerState.instance;
  final items = <String>[
    if (s.pendingStock > 0) '${s.pendingStock} pengajuan stok besok menunggu',
    if (s.pendingRefill > 0) '${s.pendingRefill} refill menunggu',
    if (s.pendingReports > 0)
      '${s.pendingReports} laporan kerusakan belum dicek',
    if (s.pendingAbsen > 0) '${s.pendingAbsen} rider menunggu verifikasi absen',
    ...s.notices,
  ];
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
            if (items.isEmpty) const Text('Semua tugas sudah beres. Mantap!'),
            for (final i in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  const Icon(Icons.circle, size: 8, color: checkerRed),
                  const SizedBox(width: 8),
                  Expanded(child: Text(i)),
                ]),
              ),
          ],
        ),
      ),
    ),
  );
}
