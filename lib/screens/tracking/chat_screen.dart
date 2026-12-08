import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../widgets/flow_header.dart';

class _Msg {
  const _Msg(this.text, this.time, this.mine);
  final String text, time;
  final bool mine;
}

/// Chat dengan rider (Bang Dayat).
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final List<_Msg> _messages = [
    const _Msg('Halo Bang, saya di Lobi Gedung B ya', '09.31', true),
    const _Msg('Siap kak, kopinya sudah jalan. Kira-kira 5 menit lagi sampai.',
        '09.32', false),
    const _Msg('Oke Bang, saya tunggu di dekat meja satpam', '09.32', true),
    const _Msg('Mohon tunggu sebentar ya kak', '09.34', false),
  ];

  void _send(String text) {
    if (text.trim().isEmpty) return;
    final now = TimeOfDay.now();
    setState(() => _messages.add(_Msg(
        text.trim(),
        '${now.hour.toString().padLeft(2, '0')}.${now.minute.toString().padLeft(2, '0')}',
        true)));
    _controller.clear();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: Column(
        children: [
          Container(
            color: AppColors.headerBg,
            padding: EdgeInsets.fromLTRB(
                14, MediaQuery.of(context).padding.top + 8, 14, 10),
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
                const SizedBox(width: 12),
                const InitialAvatar('BD',
                    color: AppColors.coffeeDark, size: 42, square: true),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bang Dayat',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.coffeeDark)),
                    Text('Pesanan KK-0291 · Diantar',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.green)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF1E4CF),
                      borderRadius: BorderRadius.circular(14)),
                  child: const Text(
                      'Obrolan aktif sampai 30 menit setelah pesanan selesai',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amberDark)),
                ),
                const SizedBox(height: 14),
                for (final m in _messages) _bubble(m),
              ],
            ),
          ),
          Container(
            color: AppColors.creamBg,
            padding: EdgeInsets.fromLTRB(
                16, 10, 16, MediaQuery.of(context).padding.bottom + 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Balasan cepat',
                    style: TextStyle(fontSize: 13, color: AppColors.textBrown)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final q in [
                      'Saya di dekat pintu',
                      'Mohon tunggu sebentar',
                      'Titik antar saya pindah'
                    ])
                      GestureDetector(
                        onTap: () => _send(q),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                              color: const Color(0xFFFCEBC9),
                              borderRadius: BorderRadius.circular(18)),
                          child: Text(q,
                              style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.amberDark)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        onSubmitted: _send,
                        decoration: InputDecoration(
                          hintText: 'Tulis pesan (teks saja)...',
                          filled: true,
                          fillColor: AppColors.white,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 14),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide:
                                  const BorderSide(color: Color(0xFFE5D6C0))),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide:
                                  const BorderSide(color: Color(0xFFE5D6C0))),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () => _send(_controller.text),
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                            color: AppColors.amber,
                            borderRadius: BorderRadius.circular(16)),
                        child: const Icon(Icons.send_outlined,
                            color: AppColors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(_Msg m) {
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        decoration: BoxDecoration(
          color: m.mine ? const Color(0xFFD98A3A) : AppColors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(m.text,
                  style: TextStyle(
                      fontSize: 15,
                      height: 1.3,
                      color: m.mine ? AppColors.white : AppColors.coffeeDark)),
            ),
            const SizedBox(height: 4),
            Text(m.time,
                style: TextStyle(
                    fontSize: 11,
                    color: m.mine
                        ? const Color(0xCCFFFFFF)
                        : AppColors.textBrown)),
          ],
        ),
      ),
    );
  }
}
