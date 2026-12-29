import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/rider_state.dart';
import '../../widgets/menu_photo.dart';
import '../../widgets/profile_photo.dart';
import '../../widgets/sheets.dart';

/// Tab aktif di kerangka rider: 0 Beranda, 1 Riwayat, 2 Rekap dan Absen, 3 Akun.
final ValueNotifier<int> riderTab = ValueNotifier<int>(0);

const Color riderPanel = Color(0xFFF6EEDF);
const Color riderCard = Color(0xFFD9D1C2);
const Color riderDark = Color(0xFF2B1810);
const Color riderTeal = Color(0xFF0E6B73);

/// Warna teks sekunder rider (lebih gelap supaya mudah dibaca).
const Color riderMuted = Color(0xFF3F2A1E);

/// Warna teks utama rider.
const Color riderInk = Color(0xFF1B0F09);

/// Rute kerangka rider (dipakai untuk kembali ke Beranda rider).
const String riderRoute = '/rider';

void goRiderTab(BuildContext context, int i) {
  riderTab.value = i;
  Navigator.popUntil(
      context, (r) => r.settings.name == riderRoute || r.isFirst);
}

/// Kerangka halaman rider: kepala kuning "Halo, Dayat!" + panel krem + menu bawah.
class RiderScaffold extends StatelessWidget {
  const RiderScaffold({
    super.key,
    required this.child,
    this.navIndex,
    this.title,
    this.scroll = true,
  });
  final Widget child;
  final int? navIndex; // null = pakai riderTab
  final String? title;
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Column(
        children: [
          RiderHeader(canBack: Navigator.canPop(context) && navIndex != null),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: riderPanel,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(26)),
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: riderInk),
                  child: scroll
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
                          child: child)
                      : child,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: RiderNav(
          index: navIndex ?? riderTab.value,
          onTap: (i) => goRiderTab(context, i)),
    );
  }
}

class RiderHeader extends StatelessWidget {
  const RiderHeader({super.key, this.canBack = false});
  final bool canBack;

  @override
  Widget build(BuildContext context) {
    final s = RiderState.instance;
    return ListenableBuilder(
      listenable: RiderState.instance,
      builder: (context, _) => Container(
          color: AppColors.yellow,
          padding: EdgeInsets.fromLTRB(
              14, MediaQuery.of(context).padding.top + 10, 14, 12),
          child: Row(
            children: [
              PhotoAvatar(
                bytes: s.photo,
                letter: s.name.isEmpty ? '?' : s.name[0].toUpperCase(),
                size: 36,
                color: AppColors.coffeeDark,
                onTap: () => goRiderTab(context, 3),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Halo, ${s.name}!',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.coffeeDark)),
                    Text(
                        s.cartFromBackend
                            ? 'Gerobak ${s.cart}'
                            : 'Gerobak demo: ${s.cart}',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.coffeeDark)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => showRiderNotifications(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.notifications_none,
                      color: AppColors.coffeeDark, size: 22),
                ),
              ),
            ],
          )),
    );
  }
}

void showRiderNotifications(BuildContext context) {
  final s = RiderState.instance;
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Notifikasi',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final n in s.notifications)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline,
                        size: 18, color: AppColors.amber),
                    const SizedBox(width: 8),
                    Expanded(child: Text(n)),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class RiderNav extends StatelessWidget {
  const RiderNav({super.key, required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    (Icons.access_time, Icons.access_time_filled, 'Riwayat'),
    (Icons.assignment_outlined, Icons.assignment, 'Rekap dan Absen'),
    (Icons.person_outline, Icons.person, 'Akun'),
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
                      Icon(index == i ? _items[i].$2 : _items[i].$1,
                          size: 25,
                          color: index == i ? AppColors.amber : riderMuted),
                      const SizedBox(height: 2),
                      FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(_items[i].$3,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: index == i
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: index == i
                                      ? AppColors.amber
                                      : riderMuted))),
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

/// Tombol gelap lebar (Laporkan, Kirim, Absen, dst.).
class RiderButton extends StatelessWidget {
  const RiderButton(this.label,
      {super.key, required this.onTap, this.color = riderDark, this.icon});
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 18),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: riderCard,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

/// Tombol abu-abu terang (Refill stock, Salin pesanan kemarin).
class RiderSoftButton extends StatelessWidget {
  const RiderSoftButton(this.label,
      {super.key, required this.onTap, this.icon});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 46,
        decoration: BoxDecoration(
            color: riderCard, borderRadius: BorderRadius.circular(12)),
        alignment: Alignment.center,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: riderDark),
            const SizedBox(width: 8)
          ],
          Text(label,
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, color: riderDark)),
        ]),
      ),
    );
  }
}

class RiderCard extends StatelessWidget {
  const RiderCard(
      {super.key,
      required this.child,
      this.color = AppColors.white,
      this.padding = 14,
      this.onTap});
  final Widget child;
  final Color color;
  final double padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))
            ]),
        child: child,
      ),
    );
  }
}

/// Geser (atau ketuk) untuk menjalankan aksi.
class SlideAction extends StatefulWidget {
  const SlideAction(this.label,
      {super.key,
      required this.onDone,
      this.color = const Color(0xFFFBEBD0),
      this.textColor = AppColors.amberDark});
  final String label;
  final VoidCallback onDone;
  final Color color;
  final Color textColor;

  @override
  State<SlideAction> createState() => _SlideActionState();
}

/// Slider "geser untuk ..." : teks memudar (fade out) mengikuti posisi geseran,
/// jalur terisi warna, dan aksi jalan setelah digeser sampai ujung.
class _SlideActionState extends State<SlideAction> {
  double _x = 0;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const knob = 40.0;
      final maxX = c.maxWidth - knob - 8;
      final p = maxX <= 0 ? 0.0 : (_x / maxX).clamp(0.0, 1.0);
      final dur = _dragging ? Duration.zero : const Duration(milliseconds: 220);
      return GestureDetector(
        onHorizontalDragStart: (_) => setState(() => _dragging = true),
        onHorizontalDragUpdate: (d) =>
            setState(() => _x = (_x + d.delta.dx).clamp(0, maxX)),
        onHorizontalDragCancel: () => setState(() {
          _dragging = false;
          _x = 0;
        }),
        onHorizontalDragEnd: (_) {
          final done = _x > maxX * 0.8;
          setState(() {
            _dragging = false;
            _x = 0;
          });
          if (done) widget.onDone();
        },
        child: Container(
          height: 48,
          width: double.infinity,
          decoration: BoxDecoration(
              color: widget.color, borderRadius: BorderRadius.circular(14)),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Jalur yang terisi mengikuti knob.
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: AnimatedContainer(
                  duration: dur,
                  width: 4 + _x + knob,
                  decoration: BoxDecoration(
                      color: widget.textColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
              // Teks makin transparan saat digeser.
              Padding(
                padding: const EdgeInsets.only(left: 36),
                child: Opacity(
                  opacity: (1 - p * 1.5).clamp(0.0, 1.0),
                  child: Text(widget.label,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: widget.textColor)),
                ),
              ),
              AnimatedPositioned(
                duration: dur,
                left: 4 + _x,
                child: Container(
                  width: knob,
                  height: 40,
                  decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.chevron_right,
                      color: widget.textColor, size: 26),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

/// Dialog sukses: ceklis hijau + teks.
Future<void> showRiderSuccess(BuildContext context, String text,
    {String? button, VoidCallback? onButton}) {
  return showDialog(
    context: context,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
                color: AppColors.green, shape: BoxShape.circle),
            child: const Icon(Icons.check, color: Colors.white, size: 32),
          ),
          const SizedBox(height: 12),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.green)),
          const SizedBox(height: 14),
          RiderButton(button ?? 'OK', color: AppColors.green, onTap: () {
            Navigator.pop(ctx);
            onButton?.call();
          }),
        ]),
      ),
    ),
  );
}

String fmt(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return 'Rp.$b';
}

/// Kartu menu rider: gambar kopi kecil, nama, harga, tombol - n +.
class MenuQtyRow extends StatelessWidget {
  const MenuQtyRow({
    super.key,
    required this.menu,
    required this.sub,
    required this.qty,
    required this.onChanged,
    this.max,
  });
  final RiderMenu menu;
  final String sub;
  final int qty;
  final int? max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final off = max != null && max! <= 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
          color: off ? const Color(0xFFB5AD9E) : riderCard,
          borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        MenuPhoto(menu.name, size: 66),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(menu.name,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800)),
              Text(sub,
                  style: TextStyle(
                      fontSize: 11,
                      color: off ? AppColors.danger : riderMuted)),
              Text(fmt(menu.price),
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        _circle(Icons.remove, qty > 0 ? () => onChanged(qty - 1) : null),
        SizedBox(
            width: 30,
            child: Center(
                child: Text('$qty',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800)))),
        _circle(Icons.add,
            (max == null || qty < max!) ? () => onChanged(qty + 1) : null),
      ]),
    );
  }

  Widget _circle(IconData i, VoidCallback? t) => GestureDetector(
        onTap: t,
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
              color: t == null ? const Color(0xFF5C554A) : riderDark,
              shape: BoxShape.circle),
          child: Icon(i, size: 16, color: Colors.white),
        ),
      );
}

void riderHelp(BuildContext context) => showHelpSheet(context);
