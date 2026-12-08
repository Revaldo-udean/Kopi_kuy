import 'package:flutter/material.dart';

import '../models/menu_item.dart';

/// Foto kecil menu berdasarkan nama (dipakai di layar Rider, Checker, Master).
/// Kalau nama tidak ada di daftar menu, tampil ikon cangkir.
class MenuPhoto extends StatelessWidget {
  const MenuPhoto(this.name,
      {super.key, this.size = 44, this.radius = 10, this.zoom = true});
  final String name;
  final double size, radius;
  final bool zoom;

  void _zoom(BuildContext context, String path) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => GestureDetector(
        onTap: () => Navigator.pop(ctx),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: InteractiveViewer(child: Image.asset(path)),
            ),
          ),
        ),
      ),
    );
  }

  String? get _path {
    for (final m in menuItems) {
      if (name == m.name || name.contains(m.name)) return m.image;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = _path;
    final fallback = Container(
      width: size * 0.8,
      height: size,
      decoration: BoxDecoration(
          color: const Color(0xFFFBEBD0),
          borderRadius: BorderRadius.circular(radius)),
      child: Icon(Icons.local_cafe_outlined,
          size: size * 0.45, color: const Color(0xFFB8651B)),
    );
    if (p == null) return fallback;
    // Poster 4:5 ditampilkan utuh. Ketuk untuk memperbesar (nama menu terbaca).
    return GestureDetector(
      onTap: zoom ? () => _zoom(context, p) : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.asset(p,
            width: size * 0.8,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback),
      ),
    );
  }
}
