import 'package:flutter/foundation.dart';

/// Tab yang sedang aktif di kerangka utama (0 Beranda, 1 Riwayat, 2 Obrolan, 3 Akun).
/// Layar lain bisa mengubahnya, misalnya tombol kembali di Riwayat.
final ValueNotifier<int> mainTab = ValueNotifier<int>(0);
