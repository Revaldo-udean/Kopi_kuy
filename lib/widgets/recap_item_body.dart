import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/recap.dart';
import 'menu_photo.dart';

const _ink = Color(0xFF1B0F09);
const _muted = Color(0xFF3F2A1E);
const _line = Color(0xFFD9CDB8);

/// Rekap penjualan per item: pilih Per hari atau Per bulan.
/// Dipakai di layar Rider dan Checker (data [days] dari models/recap.dart).
class RecapItemBody extends StatefulWidget {
  const RecapItemBody(
      {super.key, required this.days, required this.menus, this.onOpenDay});
  final List<DayRecap> days; // terbaru di depan
  final List<String> menus;
  final ValueChanged<DayRecap>? onOpenDay;

  @override
  State<RecapItemBody> createState() => _RecapItemBodyState();
}

class _RecapItemBodyState extends State<RecapItemBody> {
  bool _monthly = false;
  int _dayIdx = 0;
  int _monthIdx = 0;

  List<(int, int)> get _months {
    final r = <(int, int)>[];
    for (final d in widget.days) {
      final k = (d.date.year, d.date.month);
      if (!r.contains(k)) r.add(k);
    }
    return r;
  }

  Widget _seg(String t, bool on, VoidCallback f) => Expanded(
        child: GestureDetector(
          onTap: f,
          child: Container(
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: on ? _ink : Colors.transparent,
                borderRadius: BorderRadius.circular(11)),
            child: Text(t,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: on ? Colors.white : _ink)),
          ),
        ),
      );

  Widget _chip(String t, bool on, VoidCallback f) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: f,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
                color: on ? AppColors.yellow : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: on ? _ink : _line, width: on ? 1.6 : 1)),
            child: Text(t,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w800, color: _ink)),
          ),
        ),
      );

  Widget _cell(String t, {int flex = 1, bool bold = false, bool right = true, Color color = _ink}) =>
      Expanded(
        flex: flex,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(t,
              maxLines: 1,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                  color: color)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    final months = _months;
    late final DayRecap r;
    late final String title;
    if (_monthly) {
      final m = months[_monthIdx.clamp(0, months.length - 1)];
      final list = days
          .where((d) => d.date.year == m.$1 && d.date.month == m.$2)
          .toList();
      r = sumRecap(list, DateTime(m.$1, m.$2));
      title = '${monthName(m.$2)} ${m.$1} · ${list.length} hari';
    } else {
      r = days[_dayIdx.clamp(0, days.length - 1)];
      title = sameDay(r.date, recapToday)
          ? 'Hari ini · ${longDate(r.date)}'
          : longDate(r.date);
    }
    final maxRev = widget.menus
        .map(r.revenueOf)
        .fold<int>(1, (a, b) => b > a ? b : a);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: const Color(0xFFEADFC8),
            borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          _seg('Per hari', !_monthly, () => setState(() => _monthly = false)),
          _seg('Per bulan', _monthly, () => setState(() => _monthly = true)),
        ]),
      ),
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          if (_monthly)
            for (var i = 0; i < months.length; i++)
              _chip('${monthName(months[i].$2)} ${months[i].$1}',
                  i == _monthIdx, () => setState(() => _monthIdx = i))
          else
            for (var i = 0; i < days.length && i < 14; i++)
              _chip(sameDay(days[i].date, recapToday) ? 'Hari ini' : shortDate(days[i].date).substring(0, 6),
                  i == _dayIdx, () => setState(() => _dayIdx = i)),
        ]),
      ),
      const SizedBox(height: 14),
      Text(title,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w800, color: _ink)),
      const SizedBox(height: 8),
      Row(children: [
        _sum('Total cup', '${r.totalCups}'),
        const SizedBox(width: 8),
        _sum('Pendapatan', rpf(r.revenue)),
        const SizedBox(width: 8),
        _sum('Rusak', '${r.totalBroken}',
            color: r.totalBroken > 0 ? AppColors.danger : _ink),
      ]),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _line)),
        child: Column(children: [
          Row(children: [
            const SizedBox(width: 38),
            _cell('Menu', flex: 3, bold: true, right: false),
            _cell('Cup', bold: true),
            _cell('Rusak', bold: true),
            _cell('Pendapatan', flex: 3, bold: true),
          ]),
          const Divider(height: 18, color: _line),
          for (final m in widget.menus) ...[
            Row(children: [
              Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: MenuPhoto(m, size: 38, radius: 7)),
              _cell(m, flex: 3, right: false),
              _cell('${r.cups[m] ?? 0}'),
              _cell('${r.broken[m] ?? 0}',
                  color: (r.broken[m] ?? 0) > 0 ? AppColors.danger : _ink),
              _cell(rpf(r.revenueOf(m)), flex: 3),
            ]),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: r.revenueOf(m) / maxRev,
                minHeight: 6,
                backgroundColor: const Color(0xFFF0E6D2),
                valueColor: const AlwaysStoppedAnimation(AppColors.amber),
              ),
            ),
            const SizedBox(height: 11),
          ],
          const Divider(height: 10, color: _line),
          Row(children: [
            const SizedBox(width: 38),
            _cell('Total', flex: 3, bold: true, right: false),
            _cell('${r.totalCups}', bold: true),
            _cell('${r.totalBroken}', bold: true),
            _cell(rpf(r.revenue), flex: 3, bold: true),
          ]),
        ]),
      ),
      if (!_monthly && widget.onOpenDay != null) ...[
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: () => widget.onOpenDay!(r),
            style: ElevatedButton.styleFrom(
                backgroundColor: _ink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                textStyle:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            child: const Text('Lihat detail transaksi hari ini'),
          ),
        ),
      ],
    ]);
  }

  Widget _sum(String l, String v, {Color color = _ink}) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: _muted)),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(v,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800, color: color)),
            ),
          ]),
        ),
      );
}
