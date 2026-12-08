import 'package:flutter/material.dart';

/// Data satu menu kopi/minuman.
class MenuItem {
  const MenuItem({
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    required this.colors,
    this.image,
  });

  final String name;
  final String category; // 'Kopi' atau 'Non-kopi'
  final int price;
  final int stock; // 0 = habis
  final List<Color> colors; // warna gradasi (cadangan kalau gambar gagal dimuat)
  final String? image; // foto menu (assets/images/menu_*.jpg)

  bool get soldOut => stock == 0;
  bool get almostOut => stock > 0 && stock <= 3;
}

const menuItems = <MenuItem>[
  MenuItem(
      name: 'Aren Latte',
      category: 'Kopi',
      price: 18000,
      stock: 5,
      image: 'assets/images/menu_aren_latte.jpg',
      colors: [Color(0xFFC68B59), Color(0xFF7A4526)]),
  MenuItem(
      name: 'Kopi Susu',
      category: 'Kopi',
      price: 15000,
      stock: 2,
      image: 'assets/images/menu_kopi_susu.jpg',
      colors: [Color(0xFFE3AE7B), Color(0xFF9A5C34)]),
  MenuItem(
      name: 'Americano',
      category: 'Kopi',
      price: 12000,
      stock: 12,
      image: 'assets/images/menu_americano.jpg',
      colors: [Color(0xFF5A3522), Color(0xFF2A1810)]),
  MenuItem(
      name: 'Ice Chocolate',
      category: 'Non-kopi',
      price: 16000,
      stock: 8,
      image: 'assets/images/menu_ice_chocolate.jpg',
      colors: [Color(0xFFA0603A), Color(0xFF5C3320)]),
  MenuItem(
      name: 'Ice Tea Selasih',
      category: 'Non-kopi',
      price: 14000,
      stock: 0,
      image: 'assets/images/menu_ice_tea_selasih.jpg',
      colors: [Color(0xFFF2B552), Color(0xFFF07C16)]),
  MenuItem(
      name: 'Matcha Latte',
      category: 'Non-kopi',
      price: 17000,
      stock: 6,
      image: 'assets/images/menu_matcha_latte.jpg',
      colors: [Color(0xFFC1D69A), Color(0xFF6E9E4F)]),
  MenuItem(
      name: 'Citrus Americano',
      category: 'Kopi',
      price: 15000,
      stock: 9,
      image: 'assets/images/menu_citrus_americano.jpg',
      colors: [Color(0xFF5A3522), Color(0xFF2A1810)]),
  MenuItem(
      name: 'Hazelnut Latte',
      category: 'Kopi',
      price: 18000,
      stock: 7,
      image: 'assets/images/menu_hazelnut_latte.jpg',
      colors: [Color(0xFFC68B59), Color(0xFF7A4526)]),
  MenuItem(
      name: 'Caramel Latte',
      category: 'Kopi',
      price: 18000,
      stock: 4,
      image: 'assets/images/menu_caramel_latte.jpg',
      colors: [Color(0xFFE3AE7B), Color(0xFF9A5C34)]),
  MenuItem(
      name: 'Milk Tea Boba',
      category: 'Non-kopi',
      price: 17000,
      stock: 10,
      image: 'assets/images/menu_milk_tea_boba.jpg',
      colors: [Color(0xFFA0603A), Color(0xFF5C3320)]),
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
