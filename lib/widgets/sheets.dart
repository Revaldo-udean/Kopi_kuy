import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/routes/app_routes.dart';
import '../core/theme/app_colors.dart';
import '../models/cart.dart';
import '../models/menu_item.dart';
import '../models/user.dart';

/// Notifikasi kecil di bawah layar.
void snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<void> copyText(BuildContext context, String text, String message) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) snack(context, message);
}

Future<T?> _sheet<T>(
    BuildContext context, Widget Function(BuildContext) builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(
          22,
          12,
          22,
          MediaQuery.of(ctx).viewInsets.bottom +
              MediaQuery.of(ctx).padding.bottom +
              22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                      color: const Color(0xFFE5D6C0),
                      borderRadius: BorderRadius.circular(3))),
            ),
            builder(ctx),
          ],
        ),
      ),
    ),
  );
}

Widget _title(String t, [String? sub]) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t,
              style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.coffeeDark)),
          if (sub != null)
            Text(sub,
                style: const TextStyle(
                    fontSize: 13.5, color: AppColors.textBrown)),
        ],
      ),
    );

Widget _primaryButton(String label, VoidCallback onTap) => SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.coffeeDark,
          foregroundColor: AppColors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        child: Text(label),
      ),
    );

InputDecoration _input(String hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFFCF6EA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFF0E2C8))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFF0E2C8))),
    );

// ---------------------------------------------------------------- Bantuan
void showHelpSheet(BuildContext context) {
  _sheet(context, (ctx) {
    Widget contact(IconData icon, String label, String value) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: const Color(0xFFFCF3E4),
              borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Icon(icon, color: AppColors.amberDark),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.textBrown)),
                    Text(value,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.coffeeDark)),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  copyText(context, value, '$label disalin');
                },
                child: const Text('Salin'),
              ),
            ],
          ),
        );

    const faqs = [
      (
        'Kapan pesananku sampai?',
        'Rata-rata 5 sampai 10 menit. Pantau di Peta langsung atau Pelacakan.'
      ),
      (
        'Bagaimana refund bekerja?',
        'Jika pesanan dibatalkan setelah bayar, dana kembali otomatis ke metode bayar asal maksimal 1x24 jam.'
      ),
      (
        'Apa itu Kuy Bareng!?',
        'Patungan otomatis: tiap anggota membayar menu miliknya sendiri tanpa ongkos tambahan.'
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title('Bantuan', 'Tim kami siap membantu jika ada kendala.'),
        contact(Icons.chat_outlined, 'WhatsApp Kopi Kuy', '+62 812-0000-1234'),
        contact(Icons.mail_outline, 'Email', 'bantuan@kopikuy.id'),
        const SizedBox(height: 6),
        const Text('Pertanyaan umum',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.coffeeDark)),
        for (final f in faqs)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            collapsedShape: const Border(),
            title: Text(f.$1,
                style: const TextStyle(
                    fontSize: 14.5, fontWeight: FontWeight.w700)),
            childrenPadding: const EdgeInsets.only(bottom: 10),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(f.$2,
                    style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: AppColors.textBrown)),
              ),
            ],
          ),
      ],
    );
  });
}

// ------------------------------------------------------------- Notifikasi
void showNotificationsSheet(BuildContext context) {
  _sheet(context, (ctx) {
    const list = [
      (
        Icons.local_cafe_outlined,
        'Pesanan KK-0291 selesai',
        '+52 poin masuk ke saldomu',
        '09.30'
      ),
      (
        Icons.local_offer_outlined,
        'Kupon baru: KUYHEMAT',
        'Potongan Rp5.000 untuk pesananmu',
        'Kemarin'
      ),
      (
        Icons.group_outlined,
        'Lutfi mengajakmu Kuy Bareng!',
        'Ruang KUY7Q2 menunggu menumu',
        'Kemarin'
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title('Notifikasi'),
        for (final n in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: const Color(0xFFFCF0DC),
                      borderRadius: BorderRadius.circular(14)),
                  child: Icon(n.$1, color: AppColors.amberDark),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.$2,
                          style: const TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w800)),
                      Text(n.$3,
                          style: const TextStyle(
                              fontSize: 12.5, color: AppColors.textBrown)),
                    ],
                  ),
                ),
                Text(n.$4,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textBrown)),
              ],
            ),
          ),
      ],
    );
  });
}

// ------------------------------------------------------------ Riwayat poin
void showPointsHistorySheet(BuildContext context) {
  _sheet(context, (ctx) {
    final user = UserProfile.instance;
    return ListenableBuilder(
      listenable: user,
      builder: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title('Riwayat poin', 'Saldo saat ini ${user.pointsText} poin'),
          for (final e in user.history)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.title,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                        Text(e.date,
                            style: const TextStyle(
                                fontSize: 12.5, color: AppColors.textBrown)),
                      ],
                    ),
                  ),
                  Text('${e.delta > 0 ? '+' : ''}${e.delta}',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: e.delta > 0
                              ? AppColors.green
                              : AppColors.danger)),
                ],
              ),
            ),
        ],
      ),
    );
  });
}

// ---------------------------------------------------------- Tukar hadiah
void showRewardsSheet(BuildContext context) {
  _sheet(context, (ctx) {
    final user = UserProfile.instance;
    return ListenableBuilder(
      listenable: user,
      builder: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title('Tukar hadiah', 'Poinmu: ${user.pointsText}'),
          for (final r in rewards)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: const Color(0xFFFCF3E4),
                  borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  const Icon(Icons.card_giftcard, color: AppColors.amberDark),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.title,
                            style: const TextStyle(
                                fontSize: 14.5, fontWeight: FontWeight.w800)),
                        Text('${r.cost} poin',
                            style: const TextStyle(
                                fontSize: 12.5, color: AppColors.textBrown)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: user.points < r.cost
                        ? null
                        : () {
                            user.redeem(r);
                            snack(context, '${r.title} berhasil ditukar');
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.amber,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Tukar'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  });
}

// -------------------------------------------------------------- Titik antar
void showDeliveryPointSheet(BuildContext context) {
  const points = [
    ('Lobi Gedung B', 'Telkom University Jakarta, Jl. Halimun Raya'),
    ('Kantin Fakultas', 'Telkom University Jakarta, Gedung A lantai 1'),
    ('Gerbang Utama', 'Telkom University Jakarta, Jl. Halimun Raya No. 1'),
  ];
  final cart = Cart.instance;
  var selected = points.indexWhere((p) => p.$1 == cart.pointName);
  if (selected < 0) selected = 0;
  final noteController = TextEditingController(text: cart.note);
  _sheet(context, (ctx) {
    return StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title('Titik antar', 'Pilih tempat rider menemuimu'),
          for (var i = 0; i < points.length; i++)
            GestureDetector(
              onTap: () => setState(() => selected = i),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCF3E4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color:
                          selected == i ? AppColors.amber : Colors.transparent,
                      width: 2),
                ),
                child: Row(
                  children: [
                    Icon(Icons.location_on_outlined,
                        color: selected == i
                            ? AppColors.amber
                            : AppColors.textBrown),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(points[i].$1,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w800)),
                          Text(points[i].$2,
                              style: const TextStyle(
                                  fontSize: 12.5, color: AppColors.textBrown)),
                        ],
                      ),
                    ),
                    if (selected == i)
                      const Icon(Icons.check_circle, color: AppColors.amber),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          TextField(
              controller: noteController,
              decoration: _input('Catatan untuk rider (opsional)')),
          const SizedBox(height: 16),
          _primaryButton('Simpan', () {
            cart.setPoint(points[selected].$1, points[selected].$2,
                noteController.text.trim());
            Navigator.pop(ctx);
            snack(context, 'Titik antar: ${points[selected].$1}');
          }),
        ],
      ),
    );
  });
}

// ------------------------------------------------------------------ Kupon
void showCouponSheet(BuildContext context) {
  final cart = Cart.instance;
  _sheet(context, (ctx) {
    return ListenableBuilder(
      listenable: cart,
      builder: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title('Kupon tersedia', 'Belanjamu ${rupiah(cart.total)}'),
          for (final c in coupons)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFCF3E4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color:
                        cart.coupon == c ? AppColors.amber : Colors.transparent,
                    width: 2),
              ),
              child: Row(
                children: [
                  const Icon(Icons.local_offer_outlined,
                      color: AppColors.amberDark),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.code,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800)),
                        Text(c.title,
                            style: const TextStyle(
                                fontSize: 12.5, color: AppColors.textBrown)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: cart.total < c.minTotal
                        ? null
                        : () {
                            cart.setCoupon(cart.coupon == c ? null : c);
                            Navigator.pop(ctx);
                            snack(
                                context,
                                cart.coupon == null
                                    ? 'Kupon dilepas'
                                    : 'Kupon ${c.code} dipakai');
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.amber,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(cart.coupon == c ? 'Lepas' : 'Pakai'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  });
}

// -------------------------------------------------------------- Pengaturan
void showSettingsSheet(BuildContext context) {
  _sheet(context, (ctx) {
    Widget row(IconData i, String l, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Icon(i, color: AppColors.amberDark),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(l,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700))),
              Text(v, style: const TextStyle(color: AppColors.textBrown)),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title('Pengaturan'),
        row(Icons.language, 'Bahasa', 'Indonesia'),
        row(Icons.brightness_6_outlined, 'Tema', 'Terang'),
        row(Icons.info_outline, 'Versi aplikasi', '1.0.0'),
        const SizedBox(height: 12),
        _primaryButton('Ubah profil', () {
          Navigator.pop(ctx);
          Navigator.pushNamed(context, AppRoutes.editProfile);
        }),
      ],
    );
  });
}

// ---------------------------------------------------------------- Lupa sandi
void showForgotPasswordSheet(BuildContext context) {
  _sheet(context, (ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(
          'Lupa kata sandi',
          'Pemulihan kata sandi otomatis belum tersedia. '
              'Tidak ada tautan reset yang akan dikirim.',
        ),
        const SizedBox(height: 16),
        _primaryButton('Kembali', () {
          Navigator.pop(ctx);
        }),
      ],
    );
  });
}
