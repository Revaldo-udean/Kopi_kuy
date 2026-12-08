import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/theme/app_colors.dart';
import 'photo_crop.dart';
import 'sheets.dart';

/// Foto profil bulat: kalau [bytes] ada tampilkan fotonya, kalau tidak tampilkan huruf awal.
class PhotoAvatar extends StatelessWidget {
  const PhotoAvatar({
    super.key,
    required this.bytes,
    required this.letter,
    this.size = 40,
    this.color = const Color(0xFFD1BC10),
    this.borderColor,
    this.onTap,
    this.showEditBadge = false,
  });
  final Uint8List? bytes;
  final String letter;
  final double size;
  final Color color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final bool showEditBadge;

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 3),
        image: bytes == null
            ? null
            : DecorationImage(image: MemoryImage(bytes!), fit: BoxFit.cover),
      ),
      child: bytes == null
          ? Text(letter,
              style: TextStyle(
                  color: AppColors.white,
                  fontSize: size * 0.43,
                  fontWeight: FontWeight.w800))
          : null,
    );
    if (onTap == null && !showEditBadge) return avatar;
    return GestureDetector(
      onTap: onTap,
      child: Stack(clipBehavior: Clip.none, children: [
        avatar,
        if (showEditBadge)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: size * 0.34 < 24 ? 24 : size * 0.34,
              height: size * 0.34 < 24 ? 24 : size * 0.34,
              decoration: const BoxDecoration(
                  color: AppColors.white, shape: BoxShape.circle),
              child: Icon(Icons.photo_camera,
                  size: 13, color: AppColors.amber),
            ),
          ),
      ]),
    );
  }
}

/// Buka pilihan ganti foto (galeri / kamera / hapus). Hasilnya dikirim ke [onChanged]
/// (null berarti foto dihapus). Bisa dipakai di web (Chrome) maupun HP.
Future<void> changeProfilePhoto(
  BuildContext context, {
  required Uint8List? current,
  required ValueChanged<Uint8List?> onChanged,
}) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text('Foto Profil',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(kIsWeb ? 'Pilih foto dari perangkat' : 'Pilih dari galeri'),
            onTap: () => Navigator.pop(ctx, 'gallery'),
          ),
          if (!kIsWeb)
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
          if (current != null)
            ListTile(
              leading: const Icon(Icons.crop),
              title: const Text('Atur posisi & crop foto ini'),
              onTap: () => Navigator.pop(ctx, 'crop'),
            ),
          if (current != null)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.danger),
              title: const Text('Hapus foto',
                  style: TextStyle(color: AppColors.danger)),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
        ]),
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  if (choice == 'delete') {
    onChanged(null);
    snack(context, 'Foto profil dihapus');
    return;
  }
  if (choice == 'crop') {
    final cropped = await Navigator.push<Uint8List>(context,
        MaterialPageRoute(builder: (_) => PhotoCropScreen(bytes: current!)));
    if (cropped != null) {
      onChanged(cropped);
      if (context.mounted) snack(context, 'Foto profil diperbarui');
    }
    return;
  }
  try {
    final file = await ImagePicker().pickImage(
      source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 600,
      maxHeight: 600,
      imageQuality: 85,
    );
    if (file == null) return; // dibatalkan
    final bytes = await file.readAsBytes();
    if (!context.mounted) return;
    // Atur posisi dan crop dulu sebelum disimpan.
    final cropped = await Navigator.push<Uint8List>(
        context, MaterialPageRoute(builder: (_) => PhotoCropScreen(bytes: bytes)));
    if (cropped == null) return; // dibatalkan
    onChanged(cropped);
    if (context.mounted) snack(context, 'Foto profil diperbarui');
  } catch (e) {
    if (context.mounted) {
      snack(context, 'Tidak bisa membuka foto. Coba lagi atau pilih file lain.');
    }
  }
}
