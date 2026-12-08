import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/back_arrow_title.dart';

/// Penilaian: "Kopimu sudah sampai!" + bintang + tag + ulasan.
class RatingScreen extends StatefulWidget {
  const RatingScreen({super.key});

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  int _stars = 5;
  final Set<String> _tags = {'Ramah', 'Cepat sampai'};

  static const _labels = [
    '',
    'Kurang',
    'Cukup',
    'Baik',
    'Bagus',
    'Mantap sekali!'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.yellow,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const BackArrowTitle('Penilaian', background: AppColors.headerBg),
            Expanded(
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.fromLTRB(18, 70, 18,
                              MediaQuery.of(context).padding.bottom + 16),
                          decoration: const BoxDecoration(
                            color: AppColors.creamBg,
                            borderRadius:
                                BorderRadius.vertical(top: Radius.circular(36)),
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('Kopimu sudah sampai!',
                                    style: TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.coffeeDark)),
                                const SizedBox(height: 6),
                                const Text(
                                    'Gimana pelayanan Bang Dayat hari ini?',
                                    style: TextStyle(
                                        fontSize: 15,
                                        color: AppColors.textBrown)),
                                const SizedBox(height: 18),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    for (var i = 1; i <= 5; i++)
                                      GestureDetector(
                                        onTap: () => setState(() => _stars = i),
                                        child: Icon(
                                            i <= _stars
                                                ? Icons.star_rounded
                                                : Icons.star_outline_rounded,
                                            size: 46,
                                            color: AppColors.amber),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(_labels[_stars],
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.amber)),
                                const SizedBox(height: 16),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    for (final t in [
                                      'Ramah',
                                      'Cepat sampai',
                                      'Kopi enak',
                                      'Kemasan rapi'
                                    ])
                                      GestureDetector(
                                        onTap: () => setState(() =>
                                            _tags.contains(t)
                                                ? _tags.remove(t)
                                                : _tags.add(t)),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 9),
                                          decoration: BoxDecoration(
                                            color: _tags.contains(t)
                                                ? AppColors.coffeeDark
                                                : AppColors.white,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                                color: const Color(0xFFF0E2C8)),
                                          ),
                                          child: Text(t,
                                              style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: _tags.contains(t)
                                                      ? AppColors.white
                                                      : AppColors.coffeeDark)),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                TextField(
                                  maxLines: 4,
                                  decoration: InputDecoration(
                                    hintText: 'Tulis ulasan singkat (opsional)',
                                    hintStyle: const TextStyle(
                                        color: AppColors.textBrown),
                                    filled: true,
                                    fillColor: AppColors.white,
                                    border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(18),
                                        borderSide: const BorderSide(
                                            color: Color(0xFFF0E2C8))),
                                    enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(18),
                                        borderSide: const BorderSide(
                                            color: Color(0xFFF0E2C8))),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  width: double.infinity,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  decoration: BoxDecoration(
                                      color: AppColors.greenBg,
                                      borderRadius: BorderRadius.circular(14)),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.card_giftcard,
                                          size: 17, color: AppColors.green),
                                      SizedBox(width: 8),
                                      Text(
                                          '+52 Poin Setia sudah masuk ke saldomu',
                                          style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.green)),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                GestureDetector(
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Terima kasih atas penilaianmu!')));
                                    Navigator.pushNamedAndRemoveUntil(
                                        context, AppRoutes.home, (r) => false);
                                  },
                                  child: Container(
                                    height: 58,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(22),
                                      gradient: const LinearGradient(colors: [
                                        Color(0xFFDB8E3C),
                                        Color(0xFFB8651B)
                                      ]),
                                    ),
                                    child: const Text('Kirim Penilaian',
                                        style: TextStyle(
                                            color: AppColors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: -46,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              width: 92,
                              height: 92,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFE59A47),
                                      Color(0xFFC77A2A)
                                    ]),
                                boxShadow: const [
                                  BoxShadow(
                                      color: Color(0x40000000),
                                      blurRadius: 16,
                                      offset: Offset(0, 8))
                                ],
                              ),
                              child: const Icon(Icons.check,
                                  color: AppColors.white, size: 46),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
