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
    this.image,
  });

  final List<Color> colors;
  final double radius;
  final double iconSize;
  final Widget? child;
  final String? image; // path foto menu; kalau kosong dipakai gradasi + ikon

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
          if (image != null)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: Image.asset(image!,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (_, __, ___) => Center(
                        child: Icon(Icons.coffee_outlined,
                            color: Colors.white, size: iconSize))),
              ),
            )
          else
            Icon(Icons.coffee_outlined, color: Colors.white, size: iconSize),
          if (child != null) child!,
        ],
      ),
    );
  }
}
