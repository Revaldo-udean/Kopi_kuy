import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/services/api_client.dart';
import '../../core/services/session_storage.dart';
import '../../models/checker_state.dart';
import '../../models/rider_state.dart';
import '../../widgets/sheets.dart';
import 'absen_qr_screen.dart';
import 'checker_widgets.dart';

/// Bagian yang sedang dibuka di tab Verifikasi: 0 Stok besok, 1 Refill, 2 Laporan, 3 Absen.
final ValueNotifier<int> verifSection = ValueNotifier<int>(0);

const _titles = [
  ('Pesanan Stok Besok', 'Berlaku Selasa, 03 Oktober 2026'),
  ('Pengajuan Refill', 'Hari ini, Senin 02 Oktober 2026'),
  ('Laporan Kerusakan', 'Perlu divalidasi checker'),
  ('Absen & Setoran', 'Senin, 02 Oktober 2026'),
];

/// Tab Verifikasi: 4 bagian (pilih lewat chip di atas).
class VerifikasiTab extends StatelessWidget {
  const VerifikasiTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([CheckerState.instance, verifSection]),
      builder: (context, _) {
        final s = CheckerState.instance;
        final sec = verifSection.value;
        final counts = [s.pendingStock, s.pendingRefill, s.pendingReports, s.pendingAbsen];
        const names = ['Stok besok', 'Refill', 'Laporan', 'Absen'];
        return Column(children: [
          CheckerHeader(title: _titles[sec].$1, subtitle: _titles[sec].$2),
          CheckerPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (var i = 0; i < 4; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => verifSection.value = i,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                              color: sec == i ? riderDark : AppColors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: checkerLine)),
                          child: Text(
                              '${names[i]}${counts[i] > 0 ? ' (${counts[i]})' : ''}',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: sec == i
                                      ? Colors.white
                                      : AppColors.coffeeDark)),
                        ),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: 14),
              if (sec == 0) const _StockBody(),
              if (sec == 1) const _RefillBody(),
              if (sec == 2) const _ReportsBody(),
              if (sec == 3) const _AbsenBody(),
            ]),
          ),
        ]);
      },
    );
  }
}

/// Dua tab kecil (Menunggu / Disetujui) seperti di desain.
class _Seg extends StatelessWidget {
  const _Seg(this.labels, this.index, this.onTap);
  final List<String> labels;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
          color: const Color(0xFFF1E9D8), borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => onTap(i),
              child: Container(
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: index == i ? AppColors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(labels[i],
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: index == i ? FontWeight.w800 : FontWeight.w500)),
              ),
            ),
          ),
      ]),
    );
  }
}

Widget _infoBox(String text, {IconData icon = Icons.info_outline, Color bg = const Color(0xFFFFF0C2), Color fg = AppColors.amberDark}) {
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 16, color: fg),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: const TextStyle(fontSize: 11))),
    ]),
  );
}

Future<String?> _askReason(BuildContext context, String title, List<String> chips) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) {
      var picked = chips.first;
      return StatefulBuilder(
        builder: (ctx, set) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: checkerLine,
                            borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 14),
                Text(title,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
                const Text('Pilih alasan. Rider akan menerima peringatan ini.',
                    style: TextStyle(fontSize: 11, color: AppColors.textBrown)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, children: [
                  for (final c in chips)
                    GestureDetector(
                      onTap: () => set(() => picked = c),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                            color: picked == c ? riderDark : AppColors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: checkerLine)),
                        child: Text(c,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: picked == c
                                    ? Colors.white
                                    : AppColors.coffeeDark)),
                      ),
                    ),
                ]),
                const SizedBox(height: 14),
                const Text('Pratinjau di aplikasi Rider',
                    style: TextStyle(fontSize: 11, color: AppColors.textBrown)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFDE7E4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF2B5AE))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Row(children: [
                      Icon(Icons.warning_amber_rounded,
                          size: 16, color: checkerRed),
                      SizedBox(width: 6),
                      Text('Peringatan dari checker',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: checkerRed)),
                    ]),
                    const SizedBox(height: 4),
                    Text('Alasan: ${picked.toLowerCase()}. Mohon perbaiki dan kirim ulang.',
                        style: const TextStyle(fontSize: 11)),
                  ]),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, picked.toLowerCase()),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: checkerRed,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        textStyle: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800)),
                    child: const Text('Kirim Peringatan'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.coffeeDark,
                        side: const BorderSide(color: checkerLine),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                    child: const Text('Batal'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

// ====================== 1. STOK BESOK ======================

class _StockBody extends StatefulWidget {
  const _StockBody();

  @override
  State<_StockBody> createState() => _StockBodyState();
}

class _StockBodyState extends State<_StockBody> {
  int _tab = 0;
  bool _loading = true;
  String? _error;
  List<StockOrder> _orders = [];
  Map<StockOrder, String> _reqIds = {};
  Map<String, int> _warehouseStock = {};
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadTomorrow();
    _timer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _loadTomorrow(silent: true),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmtTime(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$hh.$mm';
    } catch (_) {
      return '-';
    }
  }

  Future<void> _loadTomorrow({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loading = true);
    try {
      final token = await SessionStorage().readValidToken();
      if (token == null) throw StateError('Sesi Checker tidak tersedia');
      final res = await ApiClient().get(
        '/inventory/refill-requests?kind=TOMORROW',
        token: token,
      );
      final rawWh = res['warehouseStock'];
      final wh = <String, int>{};
      if (rawWh is Map) {
        rawWh.forEach((k, v) {
          wh[k.toString()] = int.tryParse(v.toString()) ?? 0;
        });
      }
      final data = res['data'];
      if (data is! List) throw StateError('Respons stok besok tidak valid');
      final orders = <StockOrder>[];
      final ids = <StockOrder, String>{};
      for (final row in data) {
        if (row is! Map || row['kind'] != 'TOMORROW') continue;
        final rawSt = (row['status'] ?? 'PENDING').toString();
        final qtyMap = <String, int>{};
        final rawItems = row['items'];
        if (rawItems is List) {
          for (final e in rawItems) {
            if (e is Map) {
              final name = (e['productName'] ?? '').toString();
              final q = int.tryParse((e['quantity'] ?? '0').toString()) ?? 0;
              if (name.isNotEmpty && q > 0) qtyMap[name] = q;
            }
          }
        }
        final uiStatus = rawSt == 'PENDING'
            ? 'menunggu'
            : rawSt == 'REJECTED'
                ? 'ditolak'
                : 'disetujui';
        final hasShort = qtyMap.entries.any(
          (e) => e.value > (wh[e.key] ?? 0),
        );
        final order = StockOrder(
          cart: (row['pushcartCode'] ?? 'CART').toString(),
          rider: (row['riderName'] ?? 'Rider').toString(),
          time: _fmtTime(row['createdAt']?.toString()),
          qty: qtyMap,
          tag: hasShort ? 'Stok kurang' : 'Baru',
          status: uiStatus,
          note: (row['note'] ?? '').toString(),
        );
        orders.add(order);
        ids[order] = row['id'].toString();
      }
      if (!mounted) return;
      setState(() {
        _orders = orders;
        _reqIds = ids;
        _warehouseStock = wh;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = CheckerState.instance;
    final waiting = _orders.where((o) => o.status == 'menunggu').toList();
    final done = _orders.where((o) => o.status == 'disetujui').toList();
    final all = _orders.where((o) => o.status != 'ditolak');
    final total = all.fold(0, (a, o) => a + o.total);
    final list = _tab == 0 ? waiting : done;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Seg(['Menunggu (${waiting.length})', 'Disetujui (${done.length})'], _tab,
          (i) => setState(() => _tab = i)),
      const SizedBox(height: 14),
      Row(children: [
        const Expanded(
            child: Text('Perlu dicek',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
        Text('${list.length} rider',
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.amberDark)),
      ]),
      const SizedBox(height: 8),
      if (_loading)
        const CCard(child: Text('Memuat pesanan stok besok...'))
      else if (_error != null)
        CCard(
          onTap: _loadTomorrow,
          child: Text('Gagal memuat: $_error (ketuk untuk coba lagi)',
              style: const TextStyle(color: checkerRed, fontSize: 12)),
        )
      else if (list.isEmpty)
        const CCard(child: Text('Belum ada pengajuan di sini.')),
      for (final o in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: CCard(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StockDetailScreen(
                    order: o,
                    requestId: _reqIds[o],
                    warehouseStock:
                        _warehouseStock.isEmpty ? null : _warehouseStock,
                  ),
                ),
              );
              await _loadTomorrow(silent: true);
            },
            child: Row(children: [
              CartBadge(o.cart),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(o.rider,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800)),
                  Text(
                      'Dikirim ${o.time} · ${o.qty.length} menu · ${o.cups} cup',
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textBrown)),
                ]),
              ),
              if (_tab == 0)
                Tag(o.tag,
                    color: o.tag == 'Stok kurang' ? checkerRed : AppColors.amberDark,
                    bg: o.tag == 'Stok kurang'
                        ? const Color(0xFFFDE7E4)
                        : const Color(0xFFFBEBD0))
              else
                const Tag('Disetujui', color: checkerGreen, bg: Color(0xFFDDF3E7)),
              const Icon(Icons.chevron_right, size: 18),
            ]),
          ),
        ),
      const SizedBox(height: 8),
      const Text('Belum kirim',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      if (s.notSent.isEmpty)
        const CCard(child: Text('Semua rider sudah mengirim pesanan.')),
      for (final n in List.of(s.notSent))
        CCard(
          child: Row(children: [
            CartBadge(n.split(' ').first, grey: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(n.substring(n.indexOf(' ') + 1),
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800)),
                const Text('Belum kirim pesanan stok',
                    style: TextStyle(fontSize: 10, color: AppColors.textBrown)),
              ]),
            ),
            GestureDetector(
              onTap: () => snack(context, 'Pengingat dikirim ke ${n.substring(n.indexOf(' ') + 1)}'),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                    border: Border.all(color: checkerLine),
                    borderRadius: BorderRadius.circular(10)),
                child: const Row(children: [
                  Icon(Icons.notifications_none, size: 14),
                  SizedBox(width: 4),
                  Text('Ingatkan',
                      style:
                          TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ]),
        ),
      const SizedBox(height: 14),
      CCard(
        color: const Color(0xFFF1E9D8),
        child: Row(children: [
          const Expanded(
              child: Text('Total semua pesanan',
                  style: TextStyle(fontSize: 12))),
          Text(rp(total),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ]),
      ),
      const SizedBox(height: 10),
      _infoBox(
          'Batas kirim pukul 20.00. Setelah itu rider tidak bisa mengubah pesanan.',
          icon: Icons.access_time),
    ]);
  }
}

class StockDetailScreen extends StatefulWidget {
  const StockDetailScreen({
    super.key,
    required this.order,
    this.requestId,
    this.warehouseStock,
  });
  final StockOrder order;
  final String? requestId;
  final Map<String, int>? warehouseStock;

  @override
  State<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends State<StockDetailScreen> {
  late final Map<String, int> _requested = Map.of(widget.order.qty);
  Map<String, int> get _warehouse =>
      widget.warehouseStock ?? CheckerState.instance.warehouse;

  late final Map<String, int> _qty = {
    for (final e in widget.order.qty.entries)
      e.key: widget.order.status == 'menunggu'
          ? e.value.clamp(0, _warehouse[e.key] ?? 0)
          : e.value
  };
  late final TextEditingController _note =
      TextEditingController(text: widget.order.note);

  int get _total => _qty.entries.fold(0, (a, e) => a + e.value * priceOf(e.key));
  int get _shortage => _requested.entries.fold(0, (a, e) {
        final g = _warehouse[e.key] ?? 0;
        return a + (e.value > g ? e.value - g : 0);
      });

  @override
  void initState() {
    super.initState();
    if (_note.text.isEmpty) {
      final short = _requested.entries.where(
          (e) => e.value > (_warehouse[e.key] ?? 0));
      _note.text = short
          .map((e) =>
              '${e.key} hanya ${_warehouse[e.key]}, stok gudang habis')
          .join('; ');
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _reject() async {
    final r = await _askReason(context, 'Tolak pesanan?',
        ['Stok gudang kurang', 'Jumlah tidak wajar', 'Lainnya']);
    if (r == null || !mounted) return;
    if (widget.requestId != null) {
      try {
        final token = await SessionStorage().readValidToken();
        if (token == null) throw StateError('Sesi Checker tidak tersedia');
        await ApiClient().post(
          '/inventory/refill-requests/${widget.requestId}/reject',
          body: {'reason': r},
          token: token,
        );
        if (!mounted) return;
        snack(context, 'Pesanan ditolak, rider diberi peringatan');
        Navigator.pop(context);
      } catch (e) {
        if (!mounted) return;
        snack(context, 'Gagal tolak pesanan: $e');
      }
      return;
    }
    CheckerState.instance.rejectStock(widget.order, r);
    snack(context, 'Pesanan ditolak, rider diberi peringatan');
    Navigator.pop(context);
  }

  Future<void> _approve() async {
    final o = widget.order;
    final selected = {
      for (final e in _qty.entries)
        if (e.value > 0) e.key: e.value
    };
    if (selected.isEmpty) {
      snack(context, 'Minimal 1 menu harus lebih dari 0');
      return;
    }
    if (widget.requestId != null) {
      try {
        final token = await SessionStorage().readValidToken();
        if (token == null) throw StateError('Sesi Checker tidak tersedia');
        final items = [
          for (final e in selected.entries)
            {'productName': e.key, 'quantity': e.value}
        ];
        final res = await ApiClient().post(
          '/inventory/refill-requests/${widget.requestId}/approve',
          body: {'items': items, 'note': _note.text.trim()},
          token: token,
        );
        final data = res['data'];
        final refCode = (data is Map ? data['referenceCode'] : null) ?? '';
        if (!mounted) return;
        await checkerSuccess(
          context,
          'Pesanan disetujui',
          'Transfer $refCode disiapkan (PREPARED) di database.',
        );
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (!mounted) return;
        snack(context, 'Gagal setujui pesanan: $e');
      }
      return;
    }
    o.qty = Map.of(_qty);
    o.note = _note.text.trim();
    CheckerState.instance.approveStock(o);
    await checkerSuccess(context, 'Pesanan disetujui',
        'Rider ${o.cart} mendapat notifikasi. Status: Disiapkan');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final g = _warehouse;
    final editable = o.status == 'menunggu';
    final reqCups = _requested.values.fold(0, (a, b) => a + b);
    final appCups = _qty.values.fold(0, (a, b) => a + b);
    return CheckerPage(
      title: 'Cek Pesanan ${o.cart}',
      subtitle: '${o.rider} · dikirim ${o.time} · untuk Selasa',
      bottom: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Expanded(
              child: Text('Total disetujui', style: TextStyle(fontSize: 12))),
          Text(rp(_total),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 10),
        if (editable)
          ActionPair(
              left: 'Tolak',
              right: 'Setujui Pesanan',
              onLeft: _reject,
              onRight: _approve)
        else
          Tag(o.status == 'disetujui' ? 'Sudah disetujui' : 'Ditolak',
              color: o.status == 'disetujui' ? checkerGreen : checkerRed,
              bg: o.status == 'disetujui'
                  ? const Color(0xFFDDF3E7)
                  : const Color(0xFFFDE7E4)),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CCard(
          child: Row(children: [
            _sum('$reqCups cup', 'diminta'),
            _sum('$appCups cup', 'disetujui'),
            _sum('$_shortage cup', 'stok kurang',
                color: _shortage > 0 ? checkerRed : AppColors.coffeeDark),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          const Expanded(
              child: Text('Rincian menu',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
          const Text('Ubah jumlah bila perlu',
              style: TextStyle(fontSize: 10, color: AppColors.amberDark)),
        ]),
        const SizedBox(height: 8),
        for (final e in _requested.entries)
          StepperRow(
            name: e.key,
            price: priceOf(e.key),
            sub: 'Minta ${e.value} · gudang ${g[e.key]}',
            qty: _qty[e.key]!,
            max: editable ? (g[e.key] ?? 0) : _qty[e.key],
            warn: e.value > (g[e.key] ?? 0),
            onChanged: (v) {
              if (editable) setState(() => _qty[e.key] = v);
            },
          ),
        const SizedBox(height: 4),
        CCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Catatan untuk rider',
                style: TextStyle(fontSize: 10, color: AppColors.textBrown)),
            TextField(
              controller: _note,
              enabled: editable,
              maxLines: 2,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: 'Tulis catatan (opsional)'),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _sum(String v, String l, {Color color = AppColors.coffeeDark}) =>
      Expanded(
        child: Column(children: [
          Text(v,
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w800, color: color)),
          Text(l, style: const TextStyle(fontSize: 10)),
        ]),
      );
}

// ====================== 2. REFILL ======================

class _RefillBody extends StatefulWidget {
  const _RefillBody();

  @override
  State<_RefillBody> createState() => _RefillBodyState();
}

class _LiveRefillItem {
  _LiveRefillItem({
    required this.id,
    required this.rawStatus,
    required this.timeLabel,
    required this.req,
    this.referenceCode,
    this.rejectReason,
  });
  final String id;
  final String rawStatus;
  final String timeLabel;
  final RefillReq req;
  final String? referenceCode;
  final String? rejectReason;
}

class _RefillBodyState extends State<_RefillBody> {
  int _tab = 0;
  bool _loading = true;
  String? _error;
  String? _busyId;
  List<_LiveRefillItem> _items = [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmtTime(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$hh.$mm';
    } catch (_) {
      return '-';
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loading = true);
    try {
      final token = await SessionStorage().readValidToken();
      if (token == null) throw StateError('Sesi Checker tidak tersedia');
      final res = await ApiClient().get('/inventory/refill-requests', token: token);
      final data = res['data'];
      if (data is! List) throw StateError('Respons refill tidak valid');
      final parsed = <_LiveRefillItem>[];
      for (final row in data) {
        if (row is! Map || row['kind'] != 'REFILL') continue;
        final rawSt = (row['status'] ?? 'PENDING').toString();
        final qtyMap = <String, int>{};
        final rawItems = row['items'];
        if (rawItems is List) {
          for (final e in rawItems) {
            if (e is Map) {
              final name = (e['productName'] ?? '').toString();
              final q = int.tryParse((e['quantity'] ?? '0').toString()) ?? 0;
              if (name.isNotEmpty && q > 0) qtyMap[name] = q;
            }
          }
        }
        final totalCups = qtyMap.values.fold(0, (a, b) => a + b);
        final summaryParts = qtyMap.entries.map((e) => '${e.key} ${e.value}').toList();
        final tLabel = _fmtTime(row['createdAt']?.toString());
        final summary = '${summaryParts.join(', ')} · $totalCups cup · $tLabel';
        final uiStatus = rawSt == 'PENDING'
            ? 'menunggu'
            : rawSt == 'APPROVED'
                ? 'diproses'
                : (rawSt == 'DISPATCHED' || rawSt == 'RECEIVED')
                    ? 'diantar'
                : rawSt == 'REJECTED'
                    ? 'ditolak'
                    : 'selesai';
        final cartCode = (row['pushcartCode'] ?? 'CART').toString();
        final riderName = (row['riderName'] ?? 'Rider').toString();
        parsed.add(_LiveRefillItem(
          id: row['id'].toString(),
          rawStatus: rawSt,
          timeLabel: tLabel,
          referenceCode: row['referenceCode']?.toString(),
          rejectReason: row['rejectReason']?.toString(),
          req: RefillReq(
            cart: cartCode,
            rider: riderName,
            summary: summary,
            qty: qtyMap,
            urgent: rawSt == 'PENDING',
            status: uiStatus,
            handover: (row['handover'] ?? 'Rider ambil').toString(),
            location: (row['location'] ?? 'Taman Suropati').toString(),
          ),
        ));
      }
      if (!mounted) return;
      setState(() {
        _items = parsed;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _completeItem(_LiveRefillItem item) async {
    if (_busyId != null) return;
    if (item.rawStatus == 'DISPATCHED') {
      snack(context, 'Menunggu Rider mengonfirmasi terima di aplikasi Rider');
      return;
    }
    setState(() => _busyId = item.id);
    try {
      final token = await SessionStorage().readValidToken();
      if (token == null) throw StateError('Sesi Checker tidak tersedia');
      await ApiClient().post(
        '/inventory/refill-requests/${item.id}/complete',
        body: {},
        token: token,
      );
      if (!mounted) return;
      snack(context, 'Refill ${item.req.cart} selesai & masuk gerobak');
      await _load(silent: true);
    } catch (e) {
      if (!mounted) return;
      snack(context, 'Gagal selesaikan refill: $e');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = _items.where((x) => x.rawStatus == 'PENDING').toList();
    final d = _items
        .where((x) =>
            x.rawStatus == 'APPROVED' ||
            x.rawStatus == 'DISPATCHED' ||
            x.rawStatus == 'RECEIVED')
        .toList();
    final f = _items
        .where((x) => x.rawStatus == 'COMPLETED' || x.rawStatus == 'REJECTED')
        .toList();
    final list = [w, d, f][_tab];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _Seg(['Menunggu (${w.length})', 'Diantar (${d.length})', 'Selesai (${f.length})'],
          _tab, (i) => setState(() => _tab = i)),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
            child: Text(['Menunggu', 'Sedang diantar', 'Selesai'][_tab],
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
        if (_tab == 0)
          const Text('Urut paling baru',
              style: TextStyle(fontSize: 11, color: AppColors.amberDark)),
      ]),
      const SizedBox(height: 8),
      if (_loading)
        const CCard(child: Text('Memuat pengajuan refill...'))
      else if (_error != null)
        CCard(
          onTap: _load,
          child: Text('Gagal memuat: $_error (ketuk untuk coba lagi)',
              style: const TextStyle(color: checkerRed, fontSize: 12)),
        )
      else if (list.isEmpty)
        const CCard(child: Text('Tidak ada refill di sini.')),
      for (final item in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: CCard(
            onTap: () async {
              if (item.rawStatus == 'PENDING') {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RefillDetailScreen(
                      req: item.req,
                      requestId: item.id,
                    ),
                  ),
                );
                await _load(silent: true);
              } else if (item.rawStatus == 'DISPATCHED' ||
                  item.rawStatus == 'RECEIVED') {
                await _completeItem(item);
              }
            },
            child: Row(children: [
              CartBadge(item.req.cart,
                  dark: item.rawStatus == 'DISPATCHED' ||
                      item.rawStatus == 'RECEIVED'),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.req.rider,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800)),
                  Text(item.req.summary,
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textBrown)),
                ]),
              ),
              if (item.rawStatus == 'PENDING')
                const Tag('Menunggu',
                    color: AppColors.amberDark,
                    bg: Color(0xFFFBEBD0)),
              if (item.rawStatus == 'APPROVED')
                const Tag('Persetujuan diproses',
                    color: AppColors.amberDark,
                    bg: Color(0xFFFBEBD0)),
              if (item.rawStatus == 'DISPATCHED')
                const Tag('Menunggu Rider',
                    color: AppColors.amberDark,
                    bg: Color(0xFFFBEBD0)),
              if (item.rawStatus == 'RECEIVED')
                Tag(
                  _busyId == item.id ? 'Menyelesaikan...' : 'Ketuk: selesai',
                  color: checkerGreen,
                  bg: const Color(0xFFDDF3E7),
                ),
              if (item.rawStatus == 'COMPLETED')
                const Icon(Icons.check_circle, color: checkerGreen, size: 18),
              if (item.rawStatus == 'REJECTED')
                const Tag('Ditolak',
                    color: checkerRed, bg: Color(0xFFFDE7E4)),
              const Icon(Icons.chevron_right, size: 18),
            ]),
          ),
        ),
      const SizedBox(height: 8),
      _infoBox('Refill hanya bisa diajukan saat status jualan Aktif.'),
    ]);
  }
}

class RefillDetailScreen extends StatefulWidget {
  const RefillDetailScreen({super.key, required this.req, this.requestId});
  final RefillReq req;
  final String? requestId;

  @override
  State<RefillDetailScreen> createState() => _RefillDetailScreenState();
}

class _RefillDetailScreenState extends State<RefillDetailScreen> {
  late final Map<String, int> _qty = Map.of(widget.req.qty);
  String _mode = 'Rider ambil';

  int get _total => _qty.entries.fold(0, (a, e) => a + e.value * priceOf(e.key));

  @override
  Widget build(BuildContext context) {
    final r = widget.req;
    final rider = RiderState.instance;
    return CheckerPage(
      title: 'Cek Refill ${r.cart}',
      subtitle: 'Bang ${r.rider} · diajukan 13.42',
      bottom: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Expanded(
              child: Text('Total refill', style: TextStyle(fontSize: 12))),
          Text(rp(_total),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 10),
        ActionPair(
            left: 'Tolak',
            right: 'Setujui Refill',
            onLeft: () async {
              if (widget.requestId != null) {
                try {
                  final token = await SessionStorage().readValidToken();
                  if (token == null) throw StateError('Sesi Checker tidak tersedia');
                  await ApiClient().post(
                    '/inventory/refill-requests/${widget.requestId}/reject',
                    body: {'reason': 'Ditolak Checker'},
                    token: token,
                  );
                  if (!mounted) return;
                  snack(context, 'Refill ditolak');
                  Navigator.pop(context);
                } catch (e) {
                  if (!mounted) return;
                  snack(context, 'Gagal tolak refill: $e');
                }
                return;
              }
              CheckerState.instance.rejectRefill(r);
              snack(context, 'Refill ditolak');
              Navigator.pop(context);
            },
            onRight: () async {
              final selected = {
                for (final e in _qty.entries)
                  if (e.value > 0) e.key: e.value
              };
              if (selected.isEmpty) {
                snack(context, 'Minimal 1 menu harus lebih dari 0');
                return;
              }
              if (widget.requestId != null) {
                try {
                  final token = await SessionStorage().readValidToken();
                  if (token == null) throw StateError('Sesi Checker tidak tersedia');
                  final items = [
                    for (final e in selected.entries)
                      {'productName': e.key, 'quantity': e.value}
                  ];
                  final res = await ApiClient().post(
                    '/inventory/refill-requests/${widget.requestId}/approve',
                    body: {'items': items, 'handover': _mode},
                    token: token,
                  );
                  final data = res['data'];
                  final refCode = (data is Map ? data['referenceCode'] : null) ?? '';
                  if (!mounted) return;
                  await checkerSuccess(
                    context,
                    'Refill Disetujui',
                    'Transfer $refCode dikirim. Menunggu Rider terima.',
                  );
                  if (mounted) Navigator.pop(context);
                } catch (e) {
                  if (!mounted) return;
                  snack(context, 'Gagal setujui refill: $e');
                }
                return;
              }
              r.qty
                ..clear()
                ..addAll(selected);
              r.handover = _mode;
              CheckerState.instance.approveRefill(r);
              await checkerSuccess(context, 'Pesanan Telah Diterima',
                  'Rider ${r.cart} sudah refill stock');
              if (mounted) Navigator.pop(context);
            }),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CCard(
          onTap: () => snack(context, 'Peta lokasi ${r.location} (simulasi)'),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: const Color(0xFFFBEBD0),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.location_on_outlined,
                  size: 18, color: AppColors.amberDark),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.location,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w800)),
                Text('1,2 km dari gudang · jualan ${rider.active ? 'Aktif' : 'Istirahat'}',
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.textBrown)),
              ]),
            ),
            const Text('Lihat peta',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.amberDark)),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: const [
          Expanded(
              child: Text('Menu refill',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
          Text('Sisa di gerobak',
              style: TextStyle(fontSize: 10, color: AppColors.amberDark)),
        ]),
        const SizedBox(height: 8),
        for (final e in widget.req.qty.entries)
          StepperRow(
            name: e.key,
            price: priceOf(e.key),
            sub: 'Sisa ${rider.sisa(e.key)} · minta ${e.value}',
            qty: _qty[e.key] ?? 0,
            max: CheckerState.instance.warehouse[e.key],
            onChanged: (v) => setState(() => _qty[e.key] = v),
          ),
        const SizedBox(height: 10),
        const Text('Cara serah terima',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Row(children: [
          for (final m in const ['Rider ambil', 'Diantar petugas'])
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: m == 'Rider ambil' ? 8 : 0),
                child: GestureDetector(
                  onTap: () => setState(() => _mode = m),
                  child: Container(
                    height: 76,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: _mode == m ? const Color(0xFFFFF7E0) : AppColors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: _mode == m ? riderDark : checkerLine,
                            width: _mode == m ? 1.6 : 1)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Icon(
                            m == 'Rider ambil'
                                ? Icons.inventory_2_outlined
                                : Icons.local_shipping_outlined,
                            size: 16),
                        const Spacer(),
                        Icon(
                            _mode == m
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            size: 16,
                            color: _mode == m ? AppColors.amberDark : Colors.black38),
                      ]),
                      const Spacer(),
                      Text(m,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

// ====================== 3. LAPORAN ======================

class _ReportsBody extends StatelessWidget {
  const _ReportsBody();

  @override
  Widget build(BuildContext context) {
    final s = CheckerState.instance;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (s.reports.isEmpty) const CCard(child: Text('Belum ada laporan.')),
      for (final d in s.reports)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: CCard(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => ReportDetailScreen(report: d))),
            child: Row(children: [
              CartBadge(d.cart),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${d.menu} · ${d.type}',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800)),
                  Text('Bang ${d.rider} · ${d.time}',
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textBrown)),
                ]),
              ),
              Tag(
                  d.status == 'menunggu'
                      ? 'Belum dicek'
                      : (d.status == 'disetujui' ? 'Disetujui' : 'Ditolak'),
                  color: d.status == 'menunggu'
                      ? AppColors.amberDark
                      : (d.status == 'disetujui' ? checkerGreen : checkerRed),
                  bg: d.status == 'menunggu'
                      ? const Color(0xFFFBEBD0)
                      : (d.status == 'disetujui'
                          ? const Color(0xFFDDF3E7)
                          : const Color(0xFFFDE7E4))),
              const Icon(Icons.chevron_right, size: 18),
            ]),
          ),
        ),
    ]);
  }
}

class ReportDetailScreen extends StatelessWidget {
  const ReportDetailScreen({super.key, required this.report});
  final DamageReport report;

  @override
  Widget build(BuildContext context) {
    final d = report;
    final open = d.status == 'menunggu';
    return CheckerPage(
      title: 'Validasi Laporan',
      subtitle: 'Gerobak ${d.cart} · Bang ${d.rider} · ${d.time}',
      bottom: open
          ? ActionPair(
              left: 'Tolak',
              right: 'Setujui Laporan',
              onLeft: () async {
                final r = await _askReason(context, 'Tolak laporan?',
                    ['Foto kurang jelas', 'Tidak rusak', 'Lainnya']);
                if (r == null || !context.mounted) return;
                CheckerState.instance.rejectReport(d, r);
                snack(context, 'Peringatan dikirim ke rider');
                Navigator.pop(context);
              },
              onRight: () async {
                CheckerState.instance.approveReport(d);
                await checkerSuccess(context, 'Laporan disetujui',
                    'Kerusakan tercatat sah, stok rider dikurangi.');
                if (context.mounted) Navigator.pop(context);
              })
          : Tag(d.status == 'disetujui' ? 'Sudah disetujui' : 'Sudah ditolak',
              color: d.status == 'disetujui' ? checkerGreen : checkerRed,
              bg: d.status == 'disetujui'
                  ? const Color(0xFFDDF3E7)
                  : const Color(0xFFFDE7E4)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          height: 200,
          width: double.infinity,
          decoration: BoxDecoration(
              color: const Color(0xFFEDE5D3),
              borderRadius: BorderRadius.circular(16)),
          child: Stack(children: [
            Positioned(
                left: 12,
                top: 12,
                child: Tag(d.type, color: Colors.white, bg: checkerRed)),
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.photo_camera_outlined, size: 20),
                ),
                const SizedBox(height: 8),
                Text('Foto dari rider · ${d.time}',
                    style: const TextStyle(fontSize: 11)),
              ]),
            ),
            Positioned(
                right: 12,
                bottom: 12,
                child: GestureDetector(
                  onTap: () => snack(context, 'Foto diperbesar (simulasi)'),
                  child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.visibility_outlined, size: 18)),
                )),
          ]),
        ),
        const SizedBox(height: 12),
        CCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _kv('Menu', d.menu, trailing: 'tersisa ${RiderState.instance.sisa(d.menu)} di gerobak'),
            const Divider(),
            _kv('Jenis kerusakan', d.type),
            const Divider(),
            _kv('Keterangan rider', d.note),
          ]),
        ),
        const SizedBox(height: 12),
        _infoBox(
            'Disetujui: tercatat rusak sah. Ditolak: rider menerima peringatan.'),
      ]),
    );
  }

  Widget _kv(String k, String v, {String? trailing}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(k, style: const TextStyle(fontSize: 10, color: AppColors.textBrown)),
          Row(children: [
            Expanded(
                child: Text(v,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w800))),
            if (trailing != null)
              Text(trailing,
                  style: const TextStyle(fontSize: 10, color: AppColors.textBrown)),
          ]),
        ],
      );
}

// ====================== 4. ABSEN & SETORAN ======================

class _AbsenBody extends StatelessWidget {
  const _AbsenBody();

  @override
  Widget build(BuildContext context) {
    final s = CheckerState.instance;
    Widget chip(AttendanceEntry a, bool morning) {
      final st = morning ? a.morningStatus : a.eveningStatus;
      final t = morning ? a.morningTime : a.eveningTime;
      final label = morning ? 'Pagi' : 'Sore';
      final enabled = st == 'menunggu';
      Color c = AppColors.textBrown;
      Color bg = const Color(0xFFF1E9D8);
      String text = '$label: belum absen';
      if (st == 'menunggu') {
        c = Colors.white;
        bg = riderDark;
        text = '$label $t · Verifikasi';
      } else if (st == 'diverifikasi') {
        c = checkerGreen;
        bg = const Color(0xFFDDF3E7);
        text = '$label $t · Beres';
      } else if (st == 'dikembalikan') {
        c = checkerRed;
        bg = const Color(0xFFFDE7E4);
        text = '$label · Dikembalikan';
      }
      return Expanded(
        child: GestureDetector(
          onTap: enabled
              ? () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => morning
                          ? AbsenPagiScreen(entry: a)
                          : AbsenSoreScreen(entry: a)))
              : () => snack(context, st == 'belum' ? 'Rider belum absen $label' : 'Sudah diproses'),
          child: Container(
            height: 36,
            alignment: Alignment.center,
            decoration:
                BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
            child: Text(text,
                style: TextStyle(
                    fontSize: 10, fontWeight: FontWeight.w700, color: c)),
          ),
        ),
      );
    }

    Widget qrBtn(bool morning) {
      final q = s.activeQr(morning);
      return Expanded(
        child: GestureDetector(
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => AbsenQrScreen(morning: morning))),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: q != null ? const Color(0xFFDDF3E7) : const Color(0xFFF1E9D8),
                borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Icon(Icons.qr_code_2,
                  color: q != null ? checkerGreen : AppColors.coffeeDark),
              const SizedBox(height: 2),
              Text('QR Absen ${morning ? 'Pagi' : 'Sore'}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              Text(q != null ? 'Aktif' : 'Buat QR',
                  style: TextStyle(
                      fontSize: 10,
                      color: q != null ? checkerGreen : AppColors.textBrown)),
            ]),
          ),
        ),
      );
    }

    return Column(children: [
      CCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Buat QR absen',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Row(children: [qrBtn(true), const SizedBox(width: 8), qrBtn(false)]),
        ]),
      ),
      const SizedBox(height: 10),
      for (final a in s.attendance)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: CCard(
            child: Column(children: [
              Row(children: [
                CartBadge(a.cart),
                const SizedBox(width: 12),
                Expanded(
                    child: Text('Bang ${a.rider}',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800))),
              ]),
              const SizedBox(height: 10),
              Row(children: [chip(a, true), const SizedBox(width: 8), chip(a, false)]),
            ]),
          ),
        ),
    ]);
  }
}

class _Item {
  const _Item(this.name, this.code, this.got, this.of, {this.note, this.ok = true});
  final String name, code;
  final int got, of;
  final String? note;
  final bool ok;
}

class AbsenPagiScreen extends StatefulWidget {
  const AbsenPagiScreen({super.key, required this.entry});
  final AttendanceEntry entry;

  @override
  State<AbsenPagiScreen> createState() => _AbsenPagiScreenState();
}

class _AbsenPagiScreenState extends State<AbsenPagiScreen> {
  static const _items = [
    _Item('Kopi Susu', 'KP-0102-A · Exp 03 Okt', 15, 15),
    _Item('Americano', 'KP-0102-B · Exp 03 Okt', 15, 15),
    _Item('Aren Latte', 'KP-0102-C', 14, 15, note: 'Selisih 1 · cup tumpah saat muat', ok: false),
    _Item('Matcha Latte', 'KP-0102-D · Exp 05 Okt', 9, 9),
    _Item('Ice Chocolate', 'KP-0102-E', 0, 15, note: 'Tanpa label · dikembalikan', ok: false),
  ];
  late final List<bool> _checked = [for (final i in _items) i.ok];
  final Set<String> _cond = {'Bersih', 'Peralatan lengkap', 'Kondisi baik'};

  int get _active {
    var t = 0;
    for (var i = 0; i < _items.length; i++) {
      if (_checked[i]) t += _items[i].got;
    }
    return t;
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.entry;
    return CheckerPage(
      title: 'Verifikasi Absen Pagi',
      subtitle: 'Gerobak ${a.cart} · Bang ${a.rider} · absen ${a.morningTime}',
      tab: 1,
      bottom: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Expanded(
              child: Text('Stok aktif setelah verifikasi',
                  style: TextStyle(fontSize: 12))),
          Text('$_active cup',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            flex: 3,
            child: SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: () {
                  CheckerState.instance.verifyAttendance(a, true, false);
                  snack(context, 'Dikembalikan ke rider untuk dicek ulang');
                  Navigator.pop(context);
                },
                style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.coffeeDark,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: checkerLine),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                child: const Text('Kembalikan',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: () async {
                  CheckerState.instance.verifyAttendance(a, true, true);
                  await checkerSuccess(context, 'Absen pagi diverifikasi',
                      'Stok aktif $_active cup sudah masuk ke gerobak ${a.cart}.');
                  if (context.mounted) Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: checkerGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                child: const Text('Verifikasi Barang',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ]),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Cek gerobak oleh rider',
                style: TextStyle(fontSize: 10, color: AppColors.textBrown)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              for (final c in const ['Bersih', 'Peralatan lengkap', 'Kondisi baik'])
                GestureDetector(
                  onTap: () => setState(() {
                    _cond.contains(c) ? _cond.remove(c) : _cond.add(c);
                  }),
                  child: Tag(c,
                      color: _cond.contains(c) ? checkerGreen : AppColors.textBrown,
                      bg: _cond.contains(c)
                          ? const Color(0xFFDDF3E7)
                          : const Color(0xFFF1E9D8)),
                ),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: const [
          Expanded(
              child: Text('Barang diterima',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
          Text('Exp terdekat di atas',
              style: TextStyle(fontSize: 10, color: AppColors.amberDark)),
        ]),
        const SizedBox(height: 8),
        CCard(
          padding: 0,
          child: Column(children: [
            for (var i = 0; i < _items.length; i++)
              InkWell(
                onTap: () => setState(() => _checked[i] = !_checked[i]),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      border: i == _items.length - 1
                          ? null
                          : const Border(bottom: BorderSide(color: checkerLine))),
                  child: Row(children: [
                    Icon(
                        _checked[i]
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        color: _checked[i]
                            ? checkerGreen
                            : (_items[i].note != null ? checkerRed : Colors.black38)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_items[i].name,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                        Text(_items[i].code,
                            style: const TextStyle(
                                fontSize: 10, color: AppColors.textBrown)),
                        if (_items[i].note != null)
                          Text(_items[i].note!,
                              style: const TextStyle(
                                  fontSize: 10, color: checkerRed)),
                      ]),
                    ),
                    Text('${_items[i].got}/${_items[i].of}',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: _items[i].got < _items[i].of
                                ? checkerRed
                                : AppColors.coffeeDark)),
                  ]),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        _infoBox('Barang tanpa kode produksi atau tanggal kedaluwarsa tidak bisa diterima.'),
      ]),
    );
  }
}

class AbsenSoreScreen extends StatefulWidget {
  const AbsenSoreScreen({super.key, required this.entry});
  final AttendanceEntry entry;

  @override
  State<AbsenSoreScreen> createState() => _AbsenSoreScreenState();
}

class _AbsenSoreScreenState extends State<AbsenSoreScreen> {
  // nama, terima, jual, rusak, sisa, fisik awal
  static const _rows = [
    ('Kopi Susu', 15, 14, 0, 1, 1),
    ('Americano', 15, 13, 1, 1, 1),
    ('Aren Latte', 14, 12, 0, 2, 1),
    ('Matcha Latte', 9, 9, 0, 0, 0),
  ];
  late final List<TextEditingController> _fisik = [
    for (final r in _rows) TextEditingController(text: '${r.$6}')
  ];

  @override
  void dispose() {
    for (final c in _fisik) {
      c.dispose();
    }
    super.dispose();
  }

  int _f(int i) => int.tryParse(_fisik[i].text) ?? 0;

  @override
  Widget build(BuildContext context) {
    final a = widget.entry;
    final r = RiderState.instance;
    final diffs = <(String, int)>[
      for (var i = 0; i < _rows.length; i++)
        if (_rows[i].$5 - _f(i) > 0) (_rows[i].$1, _rows[i].$5 - _f(i))
    ];
    final diffCups = diffs.fold(0, (x, e) => x + e.$2);
    final diffRp = diffs.fold(0, (x, e) => x + e.$2 * priceOf(e.$1));
    final received = _rows.fold(0, (x, e) => x + e.$2);
    final sold = _rows.fold(0, (x, e) => x + e.$3);
    final deposited = r.cardSent ? r.cashDeposited : 0;
    Widget cell(String t, {bool head = false, Color? c}) => Expanded(
        child: Text(t,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 11,
                fontWeight: head ? FontWeight.w700 : FontWeight.w500,
                color: c)));
    return CheckerPage(
      title: 'Verifikasi Absen Sore',
      subtitle: 'Gerobak ${a.cart} · Bang ${a.rider} · absen ${a.eveningTime}',
      bottom: Row(children: [
        Expanded(
          flex: 3,
          child: SizedBox(
            height: 50,
            child: OutlinedButton(
              onPressed: () {
                setState(() {
                  for (var i = 0; i < _rows.length; i++) {
                    _fisik[i].text = '${_rows[i].$6}';
                  }
                });
                snack(context, 'Dihitung ulang');
              },
              style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.coffeeDark,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: checkerLine),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              child: const Text('Hitung Ulang',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 4,
          child: SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: () async {
                CheckerState.instance.verifyAttendance(a, false, true);
                await checkerSuccess(
                    context,
                    'Setoran disetujui',
                    diffCups > 0
                        ? 'Selisih ${rp(diffRp)} menjadi tanggungan rider.'
                        : 'Semua sesuai, tidak ada selisih.');
                if (context.mounted) Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: checkerGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              child: const Text('Setujui Setoran',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CCard(
          child: Row(children: [
            Expanded(
                child: Column(children: [
              Text('$received',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const Text('diterima', style: TextStyle(fontSize: 10)),
            ])),
            Expanded(
                child: Column(children: [
              Text('$sold',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const Text('terjual', style: TextStyle(fontSize: 10)),
            ])),
            Expanded(
                child: Column(children: [
              Text('$diffCups',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: diffCups > 0 ? checkerRed : AppColors.coffeeDark)),
              const Text('selisih', style: TextStyle(fontSize: 10)),
            ])),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: const [
          Expanded(
              child: Text('Rekap barang',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
          Text('Isi jumlah fisik',
              style: TextStyle(fontSize: 10, color: AppColors.amberDark)),
        ]),
        const SizedBox(height: 8),
        CCard(
          padding: 10,
          child: Column(children: [
            Row(children: [
              Expanded(flex: 2, child: Text('Menu', style: const TextStyle(fontSize: 10))),
              cell('Terima', head: true),
              cell('Jual', head: true),
              cell('Rusak', head: true),
              cell('Sisa', head: true),
              cell('Fisik', head: true),
            ]),
            for (var i = 0; i < _rows.length; i++)
              Container(
                color: _rows[i].$5 - _f(i) > 0 ? const Color(0xFFFDEDEA) : null,
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Expanded(
                      flex: 2,
                      child: Text(_rows[i].$1,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700))),
                  cell('${_rows[i].$2}'),
                  cell('${_rows[i].$3}'),
                  cell('${_rows[i].$4}'),
                  cell('${_rows[i].$5}'),
                  Expanded(
                    child: SizedBox(
                      height: 28,
                      child: TextField(
                        controller: _fisik[i],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                        decoration: InputDecoration(
                            contentPadding: EdgeInsets.zero,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                                borderSide: BorderSide(
                                    color: _rows[i].$5 - _f(i) > 0
                                        ? checkerRed
                                        : checkerLine))),
                      ),
                    ),
                  ),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        if (diffCups > 0)
          _infoBox(
              'Selisih ${diffs.map((e) => '${e.$2} ${e.$1}').join(', ')} (${rp(diffRp)})\nDi luar rusak sah, jadi tanggungan rider.',
              icon: Icons.warning_amber_rounded,
              bg: const Color(0xFFFDE7E4),
              fg: checkerRed)
        else
          _infoBox('Tidak ada selisih. Stok fisik sesuai.',
              icon: Icons.check_circle_outline,
              bg: const Color(0xFFDDF3E7),
              fg: checkerGreen),
        const SizedBox(height: 14),
        Row(children: const [
          Expanded(
              child: Text('Rekap uang',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800))),
          Text('Diperiksa Admin Kasir',
              style: TextStyle(fontSize: 10, color: AppColors.amberDark)),
        ]),
        const SizedBox(height: 8),
        CCard(
          child: Column(children: [
            _money('Tunai menurut sistem', rp(r.cashToday)),
            _money('QRIS tervalidasi', rp(r.qrisToday)),
            _money('Tunai disetor', rp(deposited)),
          ]),
        ),
        if (!r.cardSent) ...[
          const SizedBox(height: 10),
          _infoBox('Rider belum mengirim kartu setoran.'),
        ],
      ]),
    );
  }

  Widget _money(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Expanded(child: Text(k, style: const TextStyle(fontSize: 12))),
          Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        ]),
      );
}
