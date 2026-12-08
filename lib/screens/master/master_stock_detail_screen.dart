import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../models/master_state.dart';
import '../../widgets/menu_photo.dart';
import '../../widgets/sheets.dart';
import 'master_success_screen.dart';
import 'master_widgets.dart';

/// Detail stok satu gerobak. Terkunci sebelum checker selesai verifikasi,
/// setelah itu master bisa mengoreksi sisa stok (alasan wajib + PIN).
class MasterStockDetailScreen extends StatefulWidget {
  const MasterStockDetailScreen({super.key, required this.no});
  final String no;

  @override
  State<MasterStockDetailScreen> createState() => _MasterStockDetailState();
}

class _MasterStockDetailState extends State<MasterStockDetailScreen> {
  late final MasterCart _cart = MasterState.instance.cart(widget.no);
  late final Map<String, int> _v = {for (final i in _cart.items) i.menu: i.current};
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  int get _total => _v.values.fold(0, (a, b) => a + b);
  int get _delta => _total - _cart.back;
  bool get _dirty => _cart.items.any((i) => _v[i.menu] != i.current);

  Widget _stepBtn(IconData icon, VoidCallback? onTap) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 20, color: onTap == null ? AppColors.grey : null)),
      );

  Widget _stepper(int value, VoidCallback? minus, VoidCallback? plus) {
    return Container(
      decoration: BoxDecoration(
          color: const Color(0xFFF6F0E2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFD9CDB8))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _stepBtn(Icons.remove, minus),
        SizedBox(
            width: 30,
            child: Text('$value',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        _stepBtn(Icons.add, plus),
      ]),
    );
  }

  Widget _iconBox(String menu) => MenuPhoto(menu, size: 60, radius: 10);

  // ---------- Terkunci ----------
  Widget _locked() {
    Widget step(String t, String sub, int state, {bool last = false}) =>
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Column(children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                    color: state == 0 ? checkerGreen : Colors.transparent,
                    shape: BoxShape.circle,
                    border: state == 0
                        ? null
                        : Border.all(
                            color: state == 1
                                ? AppColors.orange
                                : const Color(0xFFD9CDB8),
                            width: 2)),
                child: state == 0
                    ? const Icon(Icons.check, size: 15, color: Colors.white)
                    : state == 1
                        ? Center(
                            child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                    color: AppColors.orange,
                                    shape: BoxShape.circle)))
                        : null,
              ),
              if (!last)
                Expanded(
                    child: Container(
                        width: 2,
                        color: state == 0
                            ? checkerGreen
                            : const Color(0xFFE2D5BB))),
            ]),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 0 : 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: state == 2 ? AppColors.textBrown : null)),
                  Text(sub,
                      style: TextStyle(
                          fontSize: 12,
                          color: state == 1
                              ? AppColors.amberDark
                              : AppColors.textBrown)),
                ]),
              ),
            ),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: AppColors.dangerBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF0B9B4))),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
                color: Colors.white, shape: BoxShape.circle),
            child: const Icon(Icons.lock_outline, color: checkerRed),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Verifikasi absen sore belum selesai',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF9B1C16))),
              SizedBox(height: 2),
              Text(
                  'Edit stok dinonaktifkan sampai checker memverifikasi barang gerobak ini.',
                  style: TextStyle(fontSize: 12, height: 1.3)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 18),
      const Text('Status verifikasi',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      CCard(
        padding: 16,
        child: Column(children: [
          step('Rider absen sore', '${_cart.rider} · ${_cart.absenTime}', 0),
          step('Checker memverifikasi barang', 'Menunggu ${_cart.verifier}', 1),
          step('Master bisa mengedit stok', 'Terkunci sampai verifikasi selesai', 2,
              last: true),
        ]),
      ),
      const SizedBox(height: 18),
      const Row(children: [
        Expanded(
            child: Text('Sisa dilaporkan rider',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
        Text('Belum bisa diubah',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.amberDark)),
      ]),
      const SizedBox(height: 8),
      for (final i in _cart.items)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Opacity(
            opacity: 0.6,
            child: CCard(
              padding: 12,
              child: Row(children: [
                _iconBox(i.menu),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(i.menu,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800)),
                    Text('Dilaporkan ${i.checker} cup',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.amberDark)),
                    const Text('Menunggu verifikasi checker',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textBrown)),
                  ]),
                ),
                _stepper(i.checker, null, null),
              ]),
            ),
          ),
        ),
    ]);
  }

  // ---------- Bisa diedit ----------
  Widget _editable() {
    final edited = _cart.status == 'edited';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: AppColors.greenBg, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
                color: Colors.white, shape: BoxShape.circle),
            child: const Icon(Icons.check, color: checkerGreen),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  edited
                      ? 'Sudah diedit master · edit stok aktif'
                      : 'Verifikasi sore selesai · edit stok aktif',
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF14724A))),
              const SizedBox(height: 2),
              Text(
                  edited
                      ? 'Diverifikasi ${_cart.verifier}. Kamu bisa mengoreksi lagi.'
                      : 'Diverifikasi ${_cart.verifier} ${_cart.time}. Kamu bisa mengoreksi stok.',
                  style: const TextStyle(fontSize: 12, height: 1.3)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 18),
      const Row(children: [
        Expanded(
            child: Text('Jumlah stok (sisa fisik)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
        Text('Ubah bila perlu',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.amberDark)),
      ]),
      const SizedBox(height: 8),
      for (final i in _cart.items) _editRow(i),
      const SizedBox(height: 10),
      const Text('Alasan perubahan (wajib)',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
        decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: masterDark, width: 1.5)),
        child: TextField(
          controller: _note,
          maxLines: 3,
          maxLength: 150,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Contoh: 1 cup ditemukan di box pendingin',
              counterStyle: TextStyle(fontSize: 11)),
        ),
      ),
    ]);
  }

  Widget _editRow(MasterItem i) {
    final v = _v[i.menu]!;
    final diff = v - i.checker;
    final changed = diff != 0;
    final gap = i.received - i.sold - i.broken - v;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: changed ? AppColors.orange : checkerLine,
                width: changed ? 1.6 : 1)),
        child: Row(children: [
          _iconBox(i.menu),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(i.menu,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                ),
                if (changed) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                        color: AppColors.orange,
                        borderRadius: BorderRadius.circular(8)),
                    child: Text('Diubah ${diff > 0 ? '+' : ''}$diff',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800)),
                  ),
                ],
              ]),
              Text('Checker: sisa ${i.checker} cup',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.amberDark)),
              Text(
                  'Terima ${i.received} · jual ${i.sold} · ${i.broken > 0 ? 'rusak ${i.broken}' : 'rusak 0'}'
                  '${changed ? ' · selisih jadi $gap' : (gap != 0 ? ' · selisih $gap' : '')}',
                  style: const TextStyle(fontSize: 11, color: AppColors.textBrown)),
            ]),
          ),
          const SizedBox(width: 6),
          _stepper(
              v,
              v > 0 ? () => setState(() => _v[i.menu] = v - 1) : null,
              () => setState(() => _v[i.menu] = v + 1)),
        ]),
      ),
    );
  }

  // ---------- Konfirmasi ----------
  void _save() {
    if (!_dirty) {
      snack(context, 'Belum ada jumlah stok yang diubah');
      return;
    }
    if (_note.text.trim().isEmpty) {
      snack(context, 'Alasan perubahan wajib diisi');
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => _ConfirmSheet(
        cart: _cart,
        values: Map.of(_v),
        onConfirm: () {
          final entry = MasterState.instance
              .applyEdit(_cart, Map.of(_v), _note.text.trim());
          Navigator.pop(ctx);
          Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  settings: const RouteSettings(name: '/master-sukses'),
                  builder: (_) => MasterSuccessScreen(
                      cart: _cart, entry: entry, total: _total)));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locked = _cart.status == 'pending';
    final sub = locked
        ? '${_cart.rider} · absen sore ${_cart.absenTime}'
        : '${_cart.rider} · diverifikasi ${_cart.verifier} ${_cart.time}';
    return MasterPage(
      title: 'Stok Gerobak ${_cart.no}',
      subtitle: sub,
      badge: true,
      nav: false,
      child: locked ? _locked() : _editable(),
      bottom: locked
          ? Row(children: [
              Expanded(
                child: MasterButton('Ingatkan Checker', outline: true, onTap: () {
                  MasterState.instance.remindChecker(_cart);
                  snack(context, 'Pengingat dikirim ke ${_cart.verifier}');
                }),
              ),
              const SizedBox(width: 12),
              const Expanded(child: MasterButton('Edit Stok', onTap: null)),
            ])
          : Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                const Expanded(
                    child: Text('Kembali ke gudang',
                        style: TextStyle(
                            fontSize: 13, color: AppColors.textBrown))),
                Text(
                    '$_total cup${_delta == 0 ? '' : ' (${_delta > 0 ? '+' : ''}$_delta)'}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    flex: 2,
                    child: MasterButton('Batal',
                        outline: true, onTap: () => Navigator.pop(context))),
                const SizedBox(width: 12),
                Expanded(
                    flex: 4,
                    child: MasterButton('Simpan Perubahan', onTap: _save)),
              ]),
            ]),
    );
  }
}

/// Lembar konfirmasi: ringkasan sebelum → sesudah + PIN master (6 angka).
class _ConfirmSheet extends StatefulWidget {
  const _ConfirmSheet(
      {required this.cart, required this.values, required this.onConfirm});
  final MasterCart cart;
  final Map<String, int> values;
  final VoidCallback onConfirm;

  @override
  State<_ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<_ConfirmSheet> {
  final _pin = TextEditingController();
  final _focus = FocusNode();
  bool _wrong = false;

  @override
  void dispose() {
    _pin.dispose();
    _focus.dispose();
    super.dispose();
  }

  Widget _row(String l, int before, int after, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
            border: last
                ? null
                : const Border(bottom: BorderSide(color: Color(0xFFE5D9C2)))),
        child: Row(children: [
          Expanded(child: Text(l, style: const TextStyle(fontSize: 13))),
          Text('$before cup',
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textBrown,
                  decoration: TextDecoration.lineThrough)),
          const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.arrow_forward, size: 14)),
          Text('$after cup',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        ]),
      );

  void _submit() {
    if (_pin.text == MasterState.pin) {
      widget.onConfirm();
    } else {
      setState(() => _wrong = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.cart;
    final rows = <Widget>[];
    var gapBefore = 0, gapAfter = 0, backBefore = 0, backAfter = 0;
    for (final i in c.items) {
      final v = widget.values[i.menu] ?? i.current;
      gapBefore += i.gap;
      gapAfter += i.received - i.sold - i.broken - v;
      backBefore += i.current;
      backAfter += v;
      if (v != i.current) rows.add(_row('${i.menu} · sisa fisik', i.current, v));
    }
    rows.add(_row('Selisih tanggungan rider', gapBefore, gapAfter));
    rows.add(_row('Kembali ke gudang', backBefore, backAfter, last: true));
    final len = _pin.text.length;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 10, 20, MediaQuery.of(context).viewInsets.bottom + 18),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(
            child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: const Color(0xFFE2D5BB),
                    borderRadius: BorderRadius.circular(3))),
          ),
          const SizedBox(height: 16),
          const Text('Konfirmasi perubahan stok',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const Text('Periksa dulu sebelum disimpan.',
              style: TextStyle(fontSize: 12, color: AppColors.textBrown)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
                color: const Color(0xFFF6EEDC),
                borderRadius: BorderRadius.circular(14)),
            child: Column(children: rows),
          ),
          const SizedBox(height: 16),
          const Text('Masukkan PIN master',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Stack(children: [
            GestureDetector(
              onTap: () => _focus.requestFocus(),
              child: Row(children: [
                for (var i = 0; i < 6; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: _wrong
                                  ? checkerRed
                                  : (i == len ? masterDark : const Color(0xFFE2D5BB)),
                              width: i == len ? 2 : 1.2)),
                      child: i < len
                          ? Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                  color: masterDark, shape: BoxShape.circle))
                          : null,
                    ),
                  ),
                ],
              ]),
            ),
            // Kolom ketik tak terlihat di atas kotak PIN.
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: _pin,
                  focusNode: _focus,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() => _wrong = false),
                  onSubmitted: (_) => _submit(),
                ),
              ),
            ),
          ]),
          if (_wrong)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('PIN salah, coba lagi.',
                  style: TextStyle(fontSize: 12, color: checkerRed)),
            )
          else
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('PIN demo: 123456',
                  style: TextStyle(fontSize: 11, color: AppColors.textBrown)),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: const Color(0xFFFFF0C9),
                borderRadius: BorderRadius.circular(14)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.shield_outlined,
                  size: 18, color: AppColors.amberDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    'Disimpan ke audit trail: siapa, kapan, sebelum → sesudah, dan alasan. Checker dan rider ${c.no} mendapat notifikasi.',
                    style: const TextStyle(fontSize: 12, height: 1.3)),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          MasterButton('Konfirmasi & Simpan',
              onTap: len == 6 ? _submit : null),
          const SizedBox(height: 10),
          MasterButton('Batal', outline: true, onTap: () => Navigator.pop(context)),
        ]),
      ),
    );
  }
}
