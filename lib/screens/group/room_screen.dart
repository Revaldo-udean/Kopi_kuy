import '../../core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../services/kuy_bareng_service.dart';
import '../../widgets/flow_header.dart';

/// Ruang Kuy Bareng!: kode ruang + daftar anggota.
class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  KuyBarengRoomData? _remoteRoom;
  bool _loading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRoom();
  }

  Future<void> _loadRoom() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    final activeRoomCode = _remoteRoom?.roomCode ?? KuyBarengService.activeRoomCode ?? '';
    if (activeRoomCode.isEmpty) return;
    final api = ApiClient();
    try {
      final svc = KuyBarengService(api);
      final code = KuyBarengService.activeRoomCode;
      final room = (code != null && code.isNotEmpty)
          ? await svc.getRoom(code)
          : await svc.createRoom(pointName: 'Lobi Gedung B · Riders 503', gerobakNo: '503');
      if (!mounted) return;
      setState(() {
        _remoteRoom = room;
        if (room == null) {
          _errorMessage = 'Belum ada sesi ruang aktif atau belum login akun customer.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Gagal memuat ruang: $e');
    } finally {
      api.close();
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showJoinDialog() async {
    final ctrl = TextEditingController(text: KuyBarengService.activeRoomCode ?? '');
    final entered = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gabung Ruang Kuy Bareng'),
        content: TextField(
          controller: ctrl,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'Masukkan kode ruang (mis. KUY7Q2)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim().toUpperCase()),
            child: const Text('Gabung'),
          ),
        ],
      ),
    );
    if (entered == null || entered.isEmpty || !mounted) return;

    final api = ApiClient();
    try {
      final room = await KuyBarengService(api).joinRoom(entered);
      if (!mounted) return;
      if (room != null) {
        setState(() => _remoteRoom = room);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bergabung ke ruang ${room.roomCode}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal gabung ruang: $e')),
        );
      }
    } finally {
      api.close();
    }
  }

  Future<void> _addSampleItem() async {
    final activeRoomCode =
        _remoteRoom?.roomCode ?? KuyBarengService.activeRoomCode ?? '';
    if (activeRoomCode.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Ruang Kuy Bareng belum aktif.')),
      );
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final api = ApiClient();
    try {
      final svc = KuyBarengService(api);
      final room = await svc.addItem(
        code: activeRoomCode,
        sku: 'AMERICANO',
        qty: 1,
      );
      if (!mounted) return;
      setState(() {
        _remoteRoom = room;
        if (room == null) {
          _errorMessage = 'Gagal menambahkan item ke ruang.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Gagal menambah item: $e');
    } finally {
      api.close();
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = _remoteRoom?.roomCode ?? KuyBarengService.activeRoomCode ?? '';
    final hasRoom = code.isNotEmpty;
    final displayCode = hasRoom ? code : '-';
    final pointText = _remoteRoom != null
        ? '${_remoteRoom!.pointName} · Riders ${_remoteRoom!.gerobakNo ?? '503'}'
        : 'Lobi Gedung B · Riders 503';
    final remoteMembers = _remoteRoom?.members;

    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF6A4A12), Color(0xFFC49A14), AppColors.yellow],
              stops: [0, 0.25, 0.5]),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child:
                          const Icon(Icons.arrow_back, color: AppColors.white),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Text('Ruang Kuy Bareng!',
                          style: TextStyle(
                              color: AppColors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700)),
                    ),
                    TextButton(
                      onPressed: _showJoinDialog,
                      child: const Text('Gabung Kode',
                          style: TextStyle(
                              color: AppColors.white,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Kode ruang',
                              style: TextStyle(
                                  color: Color(0xCCFFFFFF), fontSize: 13)),
                          const SizedBox(height: 2),
                          Text(displayCode,
                              style: const TextStyle(
                                  color: AppColors.white,
                                  fontSize: 34,
                                  letterSpacing: 3,
                                  fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                    _roundIcon(
                      Icons.add_shopping_cart_outlined,
                      const Color(0x33FFFFFF),
                      hasRoom ? _addSampleItem : () {},
                    ),
                    const SizedBox(width: 10),
                    _roundIcon(
                      Icons.copy_outlined,
                      const Color(0x33FFFFFF),
                      hasRoom
                          ? () => _copy(context, code, 'Kode ruang disalin')
                          : () {},
                    ),
                    const SizedBox(width: 10),
                    _roundIcon(
                      Icons.share_outlined,
                      AppColors.amber,
                      hasRoom
                          ? () {
                              KuyBarengService.activeRoomCode = code;
                              Navigator.pushNamed(context, AppRoutes.split);
                            }
                          : () {},
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 15, color: Color(0xDDFFFFFF)),
                      const SizedBox(width: 4),
                      Text(pointText,
                          style: const TextStyle(
                              color: Color(0xDDFFFFFF), fontSize: 13)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x26000000),
                                blurRadius: 14,
                                offset: Offset(0, 5))
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Anggota',
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.coffeeDark)),
                                Text(
                                  _loading
                                      ? 'Memuat...'
                                      : remoteMembers != null
                                          ? '${remoteMembers.length} / 10 orang'
                                          : '4 / 10 orang',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textBrown),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (remoteMembers != null && remoteMembers.isNotEmpty)
                              for (final m in remoteMembers)
                                _member(
                                  m.displayName.isNotEmpty
                                      ? m.displayName[0].toUpperCase()
                                      : 'P',
                                  m.displayName,
                                  m.itemsSummary,
                                  m.isHost ? AppColors.amber : AppColors.green,
                                  m.items.isNotEmpty ? 'Siap' : 'Memilih',
                                  m.items.isNotEmpty,
                                )
                            else
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Text(
                                  _errorMessage ?? 'Belum ada data ruang aktif. Buat atau gabung kode ruang.',
                                  style: const TextStyle(
                                      fontSize: 13, color: AppColors.textBrown),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context, String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Widget _roundIcon(IconData i, Color bg, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration:
              BoxDecoration(color: bg, borderRadius: BorderRadius.circular(13)),
          child: Icon(i, color: AppColors.white, size: 20),
        ),
      );

  Widget _member(String letter, String name, String sub, Color color,
      String status, bool ready) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          InitialAvatar(letter, color: color, size: 44, square: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.coffeeDark)),
                Text(sub,
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.textBrown)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
                color:
                    ready ? const Color(0xFFFCEBC9) : const Color(0xFFEFE8DC),
                borderRadius: BorderRadius.circular(14)),
            child: Text(status,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: ready ? AppColors.amberDark : AppColors.textBrown)),
          ),
        ],
      ),
    );
  }
}
