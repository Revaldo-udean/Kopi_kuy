import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../core/theme/app_colors.dart';

/// Layar atur foto: geser untuk memposisikan, cubit / scroll / slider untuk zoom.
/// Mengembalikan foto hasil crop (PNG persegi) lewat Navigator.pop, atau null kalau dibatalkan.
class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({super.key, required this.bytes});
  final Uint8List bytes;

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  static const double _box = 300; // ukuran area crop di layar
  final GlobalKey _captureKey = GlobalKey();

  double? _imgW, _imgH;
  double _zoom = 1; // 1 = pas menutupi area, 4 = 4x
  Offset _offset = Offset.zero;

  double _baseZoom = 1;
  Offset _baseOffset = Offset.zero;
  Offset _startFocal = Offset.zero;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    ui.decodeImageFromList(widget.bytes, (img) {
      if (!mounted) return;
      setState(() {
        _imgW = img.width.toDouble();
        _imgH = img.height.toDouble();
      });
    });
  }

  double get _cover => math.max(_box / _imgW!, _box / _imgH!);
  double get _scale => _cover * _zoom;

  Offset _clamp(Offset o, double zoom) {
    final s = _cover * zoom;
    final maxX = math.max(0.0, (_imgW! * s - _box) / 2);
    final maxY = math.max(0.0, (_imgH! * s - _box) / 2);
    return Offset(o.dx.clamp(-maxX, maxX), o.dy.clamp(-maxY, maxY));
  }

  void _setZoom(double z) {
    final zoom = z.clamp(1.0, 4.0);
    setState(() {
      _zoom = zoom;
      _offset = _clamp(_offset, zoom);
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await Future.delayed(const Duration(milliseconds: 30));
      final boundary = _captureKey.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2); // 600 x 600
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (!mounted) return;
      Navigator.pop(context, data!.buffer.asUint8List());
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memotong foto. Coba lagi.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _imgW != null;
    return Scaffold(
      backgroundColor: const Color(0xFF1B1411),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B1411),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Atur Foto'),
        leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: Column(children: [
          const SizedBox(height: 8),
          const Text('Geser foto untuk memposisikan, atur zoom dengan slider',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
          Expanded(
            child: Center(
              child: !ready
                  ? const CircularProgressIndicator(color: AppColors.yellow)
                  : SizedBox(
                      width: _box,
                      height: _box,
                      child: Listener(
                        onPointerSignal: (e) {
                          if (e is PointerScrollEvent) {
                            _setZoom(_zoom - e.scrollDelta.dy / 400);
                          }
                        },
                        child: GestureDetector(
                          onScaleStart: (d) {
                            _baseZoom = _zoom;
                            _baseOffset = _offset;
                            _startFocal = d.focalPoint;
                          },
                          onScaleUpdate: (d) {
                            final z = (_baseZoom * d.scale).clamp(1.0, 4.0);
                            setState(() {
                              _zoom = z;
                              _offset = _clamp(
                                  _baseOffset + (d.focalPoint - _startFocal), z);
                            });
                          },
                          child: Stack(children: [
                            // Yang ikut tersimpan: hanya foto di dalam kotak ini.
                            RepaintBoundary(
                              key: _captureKey,
                              child: ClipRect(
                                child: Container(
                                  width: _box,
                                  height: _box,
                                  color: Colors.black,
                                  child: Stack(children: [
                                    Positioned(
                                      left: _box / 2 - _imgW! * _scale / 2 + _offset.dx,
                                      top: _box / 2 - _imgH! * _scale / 2 + _offset.dy,
                                      width: _imgW! * _scale,
                                      height: _imgH! * _scale,
                                      child: Image.memory(widget.bytes,
                                          fit: BoxFit.fill,
                                          filterQuality: FilterQuality.high),
                                    ),
                                  ]),
                                ),
                              ),
                            ),
                            // Panduan lingkaran (tidak ikut tersimpan).
                            IgnorePointer(
                              child: CustomPaint(
                                size: const Size(_box, _box),
                                painter: _CirclePainter(),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(children: [
              const Icon(Icons.photo_size_select_small, color: Colors.white70),
              Expanded(
                child: Slider(
                  value: _zoom,
                  min: 1,
                  max: 4,
                  activeColor: AppColors.yellow,
                  onChanged: ready ? _setZoom : null,
                ),
              ),
              const Icon(Icons.photo_size_select_large, color: Colors.white70),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Row(children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton(
                    onPressed: ready
                        ? () => setState(() {
                              _zoom = 1;
                              _offset = Offset.zero;
                            })
                        : null,
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    child: const Text('Reset'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: ready && !_saving ? _save : null,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.yellow,
                        foregroundColor: AppColors.coffeeDark,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        textStyle: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800)),
                    child: Text(_saving ? 'Menyimpan...' : 'Simpan Foto'),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Menggelapkan area di luar lingkaran supaya kelihatan bagian yang akan jadi foto profil.
class _CirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(
          center: size.center(Offset.zero), radius: size.width / 2));
    canvas.drawPath(path, Paint()..color = const Color(0xAA000000));
    canvas.drawCircle(
        size.center(Offset.zero),
        size.width / 2,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
