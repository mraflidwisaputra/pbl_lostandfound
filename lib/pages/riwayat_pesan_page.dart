import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/chat_service.dart';
import '../widgets/notif_bell.dart';
import 'chat_page.dart';

class RiwayatPesanPage extends StatefulWidget {
  const RiwayatPesanPage({super.key});

  @override
  State<RiwayatPesanPage> createState() => _RiwayatPesanPageState();
}

class _RiwayatPesanPageState extends State<RiwayatPesanPage> {
  static const _navy = Color(0xFF0B4F7C);
  static const _ink = Color(0xFF0F2A47);
  static const _bg = Color(0xFFEFF6FD);

  // dibuat sekali agar tidak berlangganan ulang tiap rebuild
  late final Stream<List<RingkasanChat>> _stream =
      ChatService().streamDaftar();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset('assets/images/logo.png',
                      height: 60,
                      errorBuilder: (_, _, _) => const SizedBox(height: 60)),
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: NotifBell(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Riwayat Pesan',
                    style: GoogleFonts.sourceSans3(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _ink)),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: StreamBuilder<List<RingkasanChat>>(
                stream: _stream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Gagal memuat pesan.\n${snap.error}',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.sourceSans3(
                                fontSize: 13, color: Colors.red.shade700)),
                      ),
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final daftar = snap.data!;
                  if (daftar.isEmpty) {
                    return Center(
                      child: Text('Belum ada pesan',
                          style: GoogleFonts.sourceSans3(
                              fontSize: 15, color: Colors.grey.shade600)),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: daftar.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _kartu(daftar[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartu(RingkasanChat c) {
    return Material(
      color: _navy,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatPage(
                chatId: c.chatId,
                lawanUid: c.lawanUid,
                lawanNama: c.lawanNama,
                barangId: c.barangId,
                namaBarang: c.barangNama,
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 25,
                backgroundColor: Color(0xFFD9D9D9),
                child: Icon(Icons.person, size: 36, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(c.lawanNama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.sourceSans3(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white)),
                        ),
                        const SizedBox(width: 8),
                        Text(c.status,
                            style: GoogleFonts.sourceSans3(
                                fontSize: 10.5,
                                fontWeight: c.belumDibaca
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: c.belumDibaca
                                    ? Colors.amber.shade200
                                    : Colors.white.withValues(alpha: 0.85))),
                      ],
                    ),
                    if (c.barangNama.isNotEmpty) ...[
                      const SizedBox(height: 1),
                      Text(c.barangNama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.sourceSans3(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.8))),
                    ],
                    const SizedBox(height: 3),
                    Text(
                        c.pesanTerakhir.isEmpty
                            ? 'Belum ada pesan'
                            : c.pesanTerakhir,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.sourceSans3(
                            fontSize: 13.5,
                            fontWeight: c.belumDibaca
                                ? FontWeight.w800
                                : FontWeight.w400,
                            color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
