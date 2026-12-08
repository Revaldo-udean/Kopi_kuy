import 'package:flutter/material.dart';

/// Gambar menu sementara: kotak gradasi + ikon cangkir.
/// Nanti bisa diganti Image.asset kalau kamu ekspor foto menunya dari Figma.
class CoffeeImage extends StatelessWidget {
  const CoffeeImage({
    super.key,
    required this.colors,
    this.radius = 16,
    this.iconSize = 40,
    this.child,
  });

  final List<Color> colors;
  final double radius;
  final double iconSize;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.coffee_outlined, color: Colors.white, size: iconSize),
          if (child != null) child!,
        ],
      ),
    );
  }
}
