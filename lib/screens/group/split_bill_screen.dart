import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/services/api_client.dart';
import '../../services/kuy_bareng_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/cart.dart';
import '../../models/menu_item.dart';
import '../../widgets/flow_header.dart';

class _Member {
  const _Member(this.letter, this.name, this.amount, this.color, this.paid,
      {this.host = false});
  final String letter, name;
  final int amount;
  final Color color;
  final bool paid;
  final bool host;
}

const _members = [
  _Member('R', 'Raehan (kamu)', 18000, AppColors.amber, false, host: true),
  _Member('F', 'Faiz', 30000, Color(0xFF5A3522), true),
  _Member('V', 'Revaldo', 12000, AppColors.green, false),
  _Member('L', 'Lutfi', 33000, Color(0xFF6B4FC8), true),
];

/// Daftar anggota + status bayar (dipakai Tagihan Patungan & Kelola Anggota).
class _Timer extends StatelessWidget {
  const _Timer();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFC49A14), Color(0xFF8A5A10)]),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Sisa waktu bayar',
              style: TextStyle(color: Color(0xDDFFFFFF), fontSize: 13)),
          const SizedBox(height: 4),
          const Text('08:42',
              style: TextStyle(
                  color: AppColors.white,
                  fontSize: 44,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: const LinearProgressIndicator(
                    value: 0.5,
                    minHeight: 7,
                    backgroundColor: Color(0x44FFFFFF),
                    color: AppColors.white,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              const Text('2 dari 4 lunas',
                  style: TextStyle(color: AppColors.white, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tagihan Patungan: siapa sudah/belum bayar + tombol bayar bagianku.
class SplitBillScreen extends StatefulWidget {
  const SplitBillScreen({super.key});

  @override
  State<SplitBillScreen> createState() => _SplitBillScreenState();
}

class _SplitBillScreenState extends State<SplitBillScreen> {
  KuyBarengRoomData? _remoteRoom;

  @override
  void initState() {
    super.initState();
    _loadRoom();
  }

  Future<void> _loadRoom() async {
    final code = KuyBarengService.activeRoomCode;
    if (code == null || code.isEmpty) return;
    final api = ApiClient();
    try {
      final room = await KuyBarengService(api).getRoom(code);
      if (!mounted || room == null) return;
      setState(() => _remoteRoom = room);
    } catch (_) {
    } finally {
      api.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayCode = _remoteRoom?.roomCode ?? KuyBarengService.activeRoomCode ?? 'KUY7Q2';
    final activeMembers = _remoteRoom != null && _remoteRoom!.members.isNotEmpty
        ? _remoteRoom!.members
            .map((m) => _Member(
                  m.displayName.isNotEmpty ? m.displayName[0].toUpperCase() : 'P',
                  m.displayName,
                  m.subtotal,
                  m.isHost ? AppColors.amber : AppColors.green,
                  m.paid,
                  host: m.isHost,
                ))
            .toList(growable: false)
        : _members;
    final totalRoom = _remoteRoom != null ? rupiah(_remoteRoom!.totalAmount) : 'Rp93.000';
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Column(
        children: [
          Container(
            color: AppColors.headerBg,
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 10, 16, 14),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: const [
                          BoxShadow(color: Color(0x1F000000), blurRadius: 6)
                        ]),
                    child: const Icon(Icons.chevron_left),
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tagihan Patungan',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.coffeeDark)),
                      Text('Ruang \$displayCode · rekap patungan',
                          style: TextStyle(
                              fontSize: 12.5, color: AppColors.textBrown)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, AppRoutes.members),
                  child: const Icon(Icons.manage_accounts_outlined,
                      color: AppColors.coffeeDark, size: 28),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const _Timer(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      for (final m in activeMembers) _row(m),
                      const Divider(color: Color(0xFFF0E2C8)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total ruang',
                              style: TextStyle(
                                  fontSize: 14, color: AppColors.textBrown)),
                          Text(totalRoom,
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.coffeeDark)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                          'Tagihan = harga menu milikmu sendiri. Tanpa ongkos tambahan.',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textBrown)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                16, 0, 16, MediaQuery.of(context).padding.bottom + 14),
            child: GestureDetector(
              onTap: () {
                // Bagianku = 1x Aren Latte (Rp18.000)
                Cart.instance.clear();
                Cart.instance.add(menuItems[0]);
                Navigator.pushNamed(context, AppRoutes.payment);
              },
              child: Container(
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                      colors: [Color(0xFFDB8E3C), Color(0xFFB8651B)]),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.qr_code_2, color: AppColors.white),
                    SizedBox(width: 8),
                    Text('Bayar Bagianku Rp18.000',
                        style: TextStyle(
                            color: AppColors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(_Member m) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          InitialAvatar(m.letter, color: m.color, size: 42, square: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.name,
                    style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coffeeDark)),
                Text(rupiah(m.amount),
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textBrown)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
                color: m.paid ? AppColors.greenBg : const Color(0xFFFCEBC9),
                borderRadius: BorderRadius.circular(14)),
            child: Text(m.paid ? '✓ Lunas' : 'Belum bayar',
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: m.paid ? AppColors.green : AppColors.amberDark)),
          ),
        ],
      ),
    );
  }
}

/// Kelola Anggota (host): bisa mengeluarkan anggota yang belum bayar.
class ManageMembersScreen extends StatelessWidget {
  const ManageMembersScreen({super.key});

  Future<void> _confirmKick(BuildContext context) async {
    final yes = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(
            22, 14, 22, MediaQuery.of(context).padding.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                      color: const Color(0xFFE5D6C0),
                      borderRadius: BorderRadius.circular(3))),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                      color: AppColors.dangerBg,
                      borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.person_remove_outlined,
                      color: AppColors.danger),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Keluarkan Revaldo?',
                          style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: AppColors.coffeeDark)),
                      Text('Belum bayar · sisa waktu 08:42',
                          style:
                              TextStyle(fontSize: 13, color: AppColors.danger)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
                'Pesanan Revaldo (1x Americano, Rp12.000) akan dibatalkan dan tidak ikut dibuat. Revaldo dapat notifikasi dan bisa bergabung lagi memakai kode ruang.',
                style: TextStyle(
                    fontSize: 13.5, height: 1.4, color: AppColors.textBrown)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: const Color(0xFFFCF3E4),
                  borderRadius: BorderRadius.circular(14)),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total ruang baru\n3 anggota',
                      style:
                          TextStyle(fontSize: 13, color: AppColors.textBrown)),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Rp93.000',
                          style: TextStyle(
                              fontSize: 12,
                              decoration: TextDecoration.lineThrough,
                              color: AppColors.textBrown)),
                      Text('Rp81.000',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppColors.coffeeDark)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.coffeeDark,
                      minimumSize: const Size.fromHeight(52),
                      side:
                          const BorderSide(color: Color(0xFFE5D6C0), width: 2),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text('Batal',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context, true),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Ya, Keluarkan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE5342B),
                      foregroundColor: AppColors.white,
                      minimumSize: const Size.fromHeight(52),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      textStyle: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (yes == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Revaldo dikeluarkan dari ruang')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Column(
        children: [
          const FlowHeader(
              title: 'Kelola Anggota', subtitle: 'Ruang KUY7Q2 · Kamu host'),
          const _Timer(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      for (final m in _members) _row(context, m),
                      const Divider(color: Color(0xFFF0E2C8)),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total ruang',
                              style: TextStyle(
                                  fontSize: 14, color: AppColors.textBrown)),
                          Text('Rp93.000',
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.coffeeDark)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                          'Anggota yang belum bayar bisa dikeluarkan. Pesanannya dibatalkan dan total ruang dihitung ulang.',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textBrown)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, _Member m) {
    final kickable = !m.paid && !m.host && m.name == 'Revaldo';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          InitialAvatar(m.letter, color: m.color, size: 42, square: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(m.name,
                          style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.coffeeDark)),
                    ),
                    if (m.host) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                            color: AppColors.coffeeDark,
                            borderRadius: BorderRadius.circular(8)),
                        child: const Text('HOST',
                            style: TextStyle(
                                color: AppColors.amber,
                                fontSize: 10,
                                fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ],
                ),
                Text(
                    kickable
                        ? '${rupiah(m.amount)} · belum bayar'
                        : rupiah(m.amount),
                    style: TextStyle(
                        fontSize: 13,
                        color:
                            kickable ? AppColors.danger : AppColors.textBrown)),
              ],
            ),
          ),
          if (kickable)
            GestureDetector(
              onTap: () => _confirmKick(context),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                    border: Border.all(color: AppColors.danger),
                    borderRadius: BorderRadius.circular(12)),
                child: const Row(
                  children: [
                    Icon(Icons.delete_outline,
                        size: 15, color: AppColors.danger),
                    SizedBox(width: 4),
                    Text('Keluarkan',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.danger)),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                  color: m.paid ? AppColors.greenBg : const Color(0xFFFCEBC9),
                  borderRadius: BorderRadius.circular(14)),
              child: Text(m.paid ? '✓ Lunas' : 'Belum bayar',
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: m.paid ? AppColors.green : AppColors.amberDark)),
            ),
        ],
      ),
    );
  }
}
