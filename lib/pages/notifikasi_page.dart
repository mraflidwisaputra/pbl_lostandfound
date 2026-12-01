import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/notifikasi_service.dart';
import 'riwayat_laporan_page.dart';
import 'riwayat_pesan_page.dart';

class NotifikasiPage extends StatefulWidget {
  const NotifikasiPage({super.key});

  @override
  State<NotifikasiPage> createState() => _NotifikasiPageState();
}

class _NotifikasiPageState extends State<NotifikasiPage> {
  static const _navy = Color(0xFF0B4F7C);
  static const _ink = Color(0xFF0F2A47);
  static const _bg = Color(0xFFEFF6FD);

  final _service = NotifikasiService();
  late final Stream<List<NotifSaya>> _stream = _service.streamSaya();
  bool _sudahDitandai = false;

  IconData _ikon(String jenis) {
    final j = jenis.toLowerCase().trim();
    if (j == 'barang_ditemukan' || j.contains('temu')) return Icons.search;
    if (j == 'laporan' || j == 'barang') return Icons.assignment_outlined;
    if (j.startsWith('klaim')) return Icons.verified_outlined;
    if (j == 'pesan' || j == 'chat') return Icons.chat_bubble_outline;
    return Icons.notifications_none;
  }

  void _buka(NotifSaya n) {
    final j = n.jenis.toLowerCase().trim();
    Widget? tujuan;
    if (j.startsWith('klaim')) {
      tujuan = const RiwayatLaporanPage(tabKlaim: true);
    } else if (j == 'laporan' || j == 'barang_ditemukan' || j == 'barang') {
      tujuan = const RiwayatLaporanPage();
    } else if (j == 'pesan' || j == 'chat') {
      tujuan = const RiwayatPesanPage();
    }
    if (tujuan == null) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => tujuan!));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, size: 28, color: _ink),
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  const SizedBox(width: 4),
                  Text('Notifikasi',
                      style: GoogleFonts.sourceSans3(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: _ink)),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Expanded(
              child: StreamBuilder<List<NotifSaya>>(
                stream: _stream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Gagal memuat notifikasi.\n${snap.error}',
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

                  // halaman dibuka -> semua dianggap sudah dibaca (sekali saja)
                  if (!_sudahDitandai && daftar.any((n) => !n.dibaca)) {
                    _sudahDitandai = true;
                    WidgetsBinding.instance.addPostFrameCallback(
                        (_) => _service.tandaiSemuaDibaca());
                  }

                  if (daftar.isEmpty) {
                    return Center(
                      child: Text('Belum ada notifikasi',
                          style: GoogleFonts.sourceSans3(
                              fontSize: 15, color: Colors.grey.shade600)),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(50, 0, 50, 24),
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

  Widget _kartu(NotifSaya n) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _buka(n),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _navy.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration:
                    const BoxDecoration(color: _navy, shape: BoxShape.circle),
                child: Icon(_ikon(n.jenis), color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.judul,
                        style: GoogleFonts.sourceSans3(
                            fontSize: 14,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: _ink)),
                    const SizedBox(height: 4),
                    Text(n.isi,
                        style:
                            GoogleFonts.sourceSans3(fontSize: 12, color: _ink)),
                    const SizedBox(height: 4),
                    Text(n.waktuText,
                        style:
                            GoogleFonts.sourceSans3(fontSize: 12, color: _ink)),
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