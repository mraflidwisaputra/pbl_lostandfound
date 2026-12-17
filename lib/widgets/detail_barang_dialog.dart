import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/item_barang.dart';
import '../pages/chat_page.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import 'foto_barang.dart';

/// Membuka popup detail barang (latar blur). Dipakai di Beranda & Daftar Barang.
void showDetailBarang(BuildContext context, ItemBarang item) {
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) => DetailBarangDialog(item: item),
    transitionBuilder: (_, anim, _, child) => FadeTransition(
      opacity: anim,
      child: ScaleTransition(
        scale: Tween(begin: 0.95, end: 1.0)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
        child: child,
      ),
    ),
  );
}

class DetailBarangDialog extends StatefulWidget {
  final ItemBarang item;
  const DetailBarangDialog({super.key, required this.item});

  @override
  State<DetailBarangDialog> createState() => _DetailBarangDialogState();
}

class _DetailBarangDialogState extends State<DetailBarangDialog> {
  static const _navy = Color(0xFF0B4F7C);
  static const _ink = Color(0xFF0F2A47);

  late final Future<String> _peranFuture = AuthService().peran();

  Future<void> _kirimPesan(BuildContext context) async {
    final item = widget.item;
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final me = FirebaseAuth.instance.currentUser;
    final peranSaya = await _peranFuture;
    final lawanUid = item.pemilikUid.isNotEmpty
        ? item.pemilikUid
        : (item.dipostingAdmin ? 'admin' : '');

    String? masalah;
    if (me == null) {
      masalah = 'Silakan login terlebih dahulu';
    } else if (item.id.isEmpty || lawanUid.isEmpty) {
      masalah = 'Pemilik laporan ini tidak dapat dihubungi';
    } else if (lawanUid == me.uid) {
      masalah = 'Ini adalah laporan Anda sendiri';
    } else if (peranSaya != 'admin' && !item.dipostingAdmin) {
      masalah = 'Sesama civitas tidak dapat chat. Chat hanya untuk laporan Admin';
    }

    if (masalah != null) {
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(masalah)));
      return;
    }

    final chatId = await ChatService().cariAtauBuatIdChat(
      barangId: item.id,
      myUid: me!.uid,
      lawanUid: lawanUid,
    );
    nav.pop(); // tutup popup dulu
    nav.push(MaterialPageRoute(
      builder: (_) => ChatPage(
        chatId: chatId,
        lawanUid: lawanUid,
        lawanNama: item.pemosting,
        barangId: item.id,
        namaBarang: item.nama,
        barang: item,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final meUid = FirebaseAuth.instance.currentUser?.uid;
    final milikSendiri = meUid != null && item.pemilikUid == meUid;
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: Material(
              color: Colors.transparent,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(6)),
                    child: Stack(
                      children: [
                        FotoBarang(
                          item.gambar,
                          width: double.infinity,
                          height: 220,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                              height: 220,
                              color: Colors.grey.shade400,
                              child: const Center(
                                  child: Icon(Icons.image_outlined, size: 48))),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                  color: Colors.black87,
                                  shape: BoxShape.circle),
                              child: const Icon(Icons.close,
                                  size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCE9F8),
                      borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(6)),
                      border: Border.all(color: const Color(0xFF8F9BD6)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.nama,
                            style: GoogleFonts.sourceSans3(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: _ink)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined,
                                size: 14, color: _navy),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(item.lokasi,
                                  style: GoogleFonts.sourceSans3(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _ink)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                            item.deskripsi.isEmpty
                                ? 'Tidak ada deskripsi'
                                : item.deskripsi,
                            style: GoogleFonts.sourceSans3(
                                fontSize: 13, color: _ink)),
                        const SizedBox(height: 20),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: _navy),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: Colors.grey.shade300,
                                  child: const Icon(Icons.person,
                                      size: 18, color: Colors.white),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Diposting Oleh',
                                        style: GoogleFonts.sourceSans3(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: _ink)),
                                    Text(item.pemosting,
                                        style: GoogleFonts.sourceSans3(
                                            fontSize: 12, color: _ink)),
                                  ],
                                ),
                                const SizedBox(width: 24),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: FutureBuilder<String>(
                            future: _peranFuture,
                            builder: (context, snap) {
                              final peranSaya = snap.data ?? 'mahasiswa';
                              final bolehChat = !milikSendiri &&
                                  (peranSaya == 'admin' || item.dipostingAdmin);
                              if (!bolehChat) {
                                return Text(
                                  milikSendiri
                                      ? 'Ini adalah laporan Anda sendiri'
                                      : 'Chat hanya tersedia pada laporan dari Admin',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.sourceSans3(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: _ink.withValues(alpha: 0.75),
                                  ),
                                );
                              }
                              return ElevatedButton.icon(
                                onPressed: () => _kirimPesan(context),
                                icon: const Icon(Icons.chat_bubble_outline,
                                    size: 14),
                                label: Text('KIRIM PESAN',
                                    style: GoogleFonts.sourceSans3(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _navy,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 18, vertical: 8),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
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
}