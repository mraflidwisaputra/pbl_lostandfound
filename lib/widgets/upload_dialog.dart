import 'dart:typed_data';
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../pages/lapor_barang_page.dart';

enum _PilihanUpload { kamera, galeri, tanpaFoto }

/// Dialog "Upload Barang Hilang" (kamera / galeri / tanpa foto),
/// lalu membuka form laporan.
Future<void> showUploadDialog(BuildContext context) async {
  // hanya pengguna yang sudah login yang boleh melapor
  if (FirebaseAuth.instance.currentUser == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Silakan login terlebih dahulu')),
    );
    return;
  }

  final _PilihanUpload? pilihan = await showGeneralDialog<_PilihanUpload>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (_, _, _) => const _UploadDialog(),
    transitionBuilder: (_, anim, _, child) =>
        FadeTransition(opacity: anim, child: child),
  );
  if (pilihan == null || !context.mounted) return;

  Uint8List? bytes;
  if (pilihan != _PilihanUpload.tanpaFoto) {
    final source = pilihan == _PilihanUpload.kamera
        ? ImageSource.camera
        : ImageSource.gallery;
    // foto diperkecil agar muat di dokumen Firestore (maks. 1 MB)
    final x = await ImagePicker()
        .pickImage(source: source, imageQuality: 70, maxWidth: 900);
    if (x == null || !context.mounted) return;
    bytes = await x.readAsBytes();
    if (!context.mounted) return;
  }

  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => LaporBarangPage(foto: bytes)),
  );
}

class _UploadDialog extends StatelessWidget {
  const _UploadDialog();

  static const _navy = Color(0xFF0B4F7C);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Container(color: Colors.white.withValues(alpha: 0.15)),
            ),
          ),
        ),
        Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 290,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              decoration: BoxDecoration(
                color: _navy,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Laporkan Barang',
                            style: GoogleFonts.sourceSans3(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.close,
                              size: 18, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _pilihan(context, Icons.photo_camera_outlined, 'Kamera',
                          _PilihanUpload.kamera),
                      const SizedBox(width: 24),
                      _pilihan(context, Icons.image_outlined, 'Galeri',
                          _PilihanUpload.galeri),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Pilih Foto (Opsional)',
                      style: GoogleFonts.sourceSans3(
                          fontSize: 13, color: Colors.white70)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.pop(context, _PilihanUpload.tanpaFoto),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.6)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text('Lanjut Tanpa Foto',
                          style: GoogleFonts.sourceSans3(
                              fontSize: 13.5, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _pilihan(BuildContext context, IconData icon, String label,
      _PilihanUpload pilihan) {
    return Material(
      color: const Color(0xFFF7FAFE),
      borderRadius: BorderRadius.circular(8),
      elevation: 4,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.pop(context, pilihan),
        child: SizedBox(
          width: 96,
          height: 70,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 30, color: _navy),
              const SizedBox(height: 2),
              Text(label,
                  style: GoogleFonts.sourceSans3(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _navy)),
            ],
          ),
        ),
      ),
    );
  }
}