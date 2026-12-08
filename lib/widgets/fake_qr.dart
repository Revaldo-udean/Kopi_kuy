import 'package:flutter/material.dart';

/// Gambar QR dekoratif yang selalu sama untuk teks [data] yang sama.
class FakeQr extends StatelessWidget {
  const FakeQr(this.data, {super.key, this.size = 220});
  final String data;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _QrPainter(data)),
      );
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data);
  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.black;
    const n = 29;
    final c = size.width / n;
    var seed = 7;
    for (final u in data.codeUnits) {
      seed = (seed * 31 + u) & 0x7fffffff;
    }
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        final finder = (x < 7 && y < 7) || (x >= n - 7 && y < 7) || (x < 7 && y >= n - 7);
        if (finder) {
          final fx = x < 7 ? x : x - (n - 7);
          final fy = y < 7 ? y : y - (n - 7);
          final edge = fx == 0 || fy == 0 || fx == 6 || fy == 6;
          final core = fx >= 2 && fx <= 4 && fy >= 2 && fy <= 4;
          if (edge || core) canvas.drawRect(Rect.fromLTWH(x * c, y * c, c + 0.5, c + 0.5), p);
        } else if ((seed >> 8) % 3 == 0) {
          canvas.drawRect(Rect.fromLTWH(x * c, y * c, c + 0.5, c + 0.5), p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter old) => old.data != data;
}
