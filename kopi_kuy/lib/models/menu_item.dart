import 'package:flutter/material.dart';

/// Data satu menu kopi/minuman.
class MenuItem {
  const MenuItem({
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    required this.colors,
  });

  final String name;
  final String category; // 'Kopi' atau 'Non-kopi'
  final int price;
  final int stock; // 0 = habis
  final List<Color> colors; // warna gradasi gambar

  bool get soldOut => stock == 0;
  bool get almostOut => stock > 0 && stock <= 3;
}

const menuItems = <MenuItem>[
  MenuItem(
      name: 'Kopi Susu Gula Aren',
      category: 'Kopi',
      price: 18000,
      stock: 5,
      colors: [Color(0xFFC68B59), Color(0xFF7A4526)]),
  MenuItem(
      name: 'Es Kopi Kuy',
      category: 'Kopi',
      price: 15000,
      stock: 2,
      colors: [Color(0xFFE3AE7B), Color(0xFF9A5C34)]),
  MenuItem(
      name: 'Kopi Hitam Dingin',
      category: 'Kopi',
      price: 12000,
      stock: 12,
      colors: [Color(0xFF5A3522), Color(0xFF2A1810)]),
  MenuItem(
      name: 'Cokelat Dingin',
      category: 'Non-kopi',
      price: 16000,
      stock: 8,
      colors: [Color(0xFFA0603A), Color(0xFF5C3320)]),
  MenuItem(
      name: 'Teh Jeruk Bali',
      category: 'Non-kopi',
      price: 14000,
      stock: 0,
      colors: [Color(0xFFF2B552), Color(0xFFF07C16)]),
  MenuItem(
      name: 'Teh Hijau Susu',
      category: 'Non-kopi',
      price: 17000,
      stock: 6,
      colors: [Color(0xFFC1D69A), Color(0xFF6E9E4F)]),
];

String rupiah(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return 'Rp$b';
}
