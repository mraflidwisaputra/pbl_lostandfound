import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';
import '../services/profil_service.dart';
import '../widgets/notif_bell.dart';
import 'ganti_password_page.dart';
import 'landing_page.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  static const _navy = Color(0xFF0B4F7C);
  static const _ink = Color(0xFF0F2A47);
  static const _bg = Color(0xFFEFF6FD);

  final _service = ProfilService();
  // dibuat sekali agar tidak berlangganan ulang tiap rebuild
  late final Stream<ProfilPengguna?> _stream = _service.streamSaya();
  bool _mengunggah = false;

  void _pesan(String t) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _ubahFoto() async {
    if (_mengunggah) return;
    // foto profil dibuat kecil agar ringan disimpan di database
    final x = await ImagePicker().pickImage(
        source: ImageSource.gallery, imageQuality: 70, maxWidth: 400);
    if (x == null) return;
    setState(() => _mengunggah = true);
    try {
      await _service.ubahFoto(await x.readAsBytes());
      if (mounted) _pesan('Foto profil diperbarui');
    } catch (e) {
      if (mounted) _pesan(AuthService.pesanError(e));
    } finally {
      if (mounted) setState(() => _mengunggah = false);
    }
  }

  Future<void> _logout() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda perlu login lagi untuk memakai aplikasi.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Keluar')),
        ],
      ),
    );
    if (ya != true || !mounted) return;
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LandingPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<ProfilPengguna?>(
                stream: _stream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Gagal memuat profil.\n${snap.error}',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.sourceSans3(
                                fontSize: 13, color: Colors.red.shade700)),
                      ),
                    );
                  }
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final p = snap.data;
                  if (p == null) {
                    return Center(
                      child: Text('Silakan login terlebih dahulu',
                          style: GoogleFonts.sourceSans3(fontSize: 15)),
                    );
                  }
                  return _isi(p);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _isi(ProfilPengguna p) {
    // Satu tampilan untuk semua pengguna (mahasiswa, dosen, staff kampus):
    // baris yang datanya kosong otomatis tidak ditampilkan.
    final baris = <(String, String)>[
      ('Email', p.email),
      ('Jurusan', p.jurusan),
      ('Prodi', p.prodi),
      ('Jabatan', p.jabatan),
      ('Status', p.status),
      ('No Telp.', p.noTelp),
      ...p.tambahan, // identitas lain dari Firestore (dataTambahan)
    ].where((e) => e.$2.isNotEmpty && e.$2 != '-').toList();

    // lebar kolom label menyesuaikan label terpanjang (mis. "Tahun Masuk")
    var terpanjang = 0;
    for (final b in baris) {
      if (b.$1.length > terpanjang) terpanjang = b.$1.length;
    }
    final lebarLabel = (terpanjang * 7.5).clamp(66.0, 130.0);

    final foto = p.fotoBytes;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 16, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Align(
            alignment: Alignment.centerRight,
            child: NotifBell(),
          ),
          const SizedBox(height: 4),
          Center(
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.grey.shade300,
                      backgroundImage: foto != null ? MemoryImage(foto) : null,
                      child: foto == null
                          ? const Icon(Icons.person,
                              size: 56, color: Colors.white)
                          : null,
                    ),
                    if (_mengunggah)
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.35),
                            shape: BoxShape.circle),
                        child: const Center(
                          child: SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                                strokeWidth: 3, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(p.nama,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.sourceSans3(
                        fontSize: 28, fontWeight: FontWeight.w800, color: _ink)),
                if (p.nomorInduk.isNotEmpty)
                  Text(p.nomorInduk,
                      style: GoogleFonts.sourceSans3(
                          fontSize: 13, color: const Color(0xFF2C4F7C))),
                const SizedBox(height: 6),
                SizedBox(
                  height: 26,
                  child: OutlinedButton(
                    onPressed: _mengunggah ? null : _ubahFoto,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _ink,
                      backgroundColor: Colors.white,
                      side: BorderSide(color: _navy.withOpacity(0.5)),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text('Ubah Foto Profil',
                        style: GoogleFonts.sourceSans3(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Container(
            height: 2,
            decoration: BoxDecoration(
              color: _navy.withOpacity(0.45),
              boxShadow: [
                BoxShadow(
                    color: _navy.withOpacity(0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 3)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Data Diri',
              style: GoogleFonts.sourceSans3(
                  fontSize: 19, fontWeight: FontWeight.w800, color: _ink)),
          const SizedBox(height: 14),
          for (final b in baris) _baris(b.$1, b.$2, lebarLabel),
          const SizedBox(height: 28),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              children: [
                _menu(
                    icon: Icons.lock_outline,
                    label: 'Ganti Password',
                    onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const GantiPasswordPage()),
                        )),
                Divider(height: 1, color: Colors.grey.shade200),
                _menu(icon: Icons.logout, label: 'Logout', onTap: _logout),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _baris(String label, String nilai, double lebar) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: lebar,
            child: Text(label,
                style: GoogleFonts.sourceSans3(fontSize: 14, color: _ink)),
          ),
          Text(': ', style: GoogleFonts.sourceSans3(fontSize: 14, color: _ink)),
          Expanded(
            child: Text(nilai,
                style: GoogleFonts.sourceSans3(fontSize: 14, color: _ink)),
          ),
        ],
      ),
    );
  }

  Widget _menu(
      {required IconData icon,
      required String label,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: _ink),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: GoogleFonts.sourceSans3(fontSize: 14, color: _ink)),
            ),
            const Icon(Icons.chevron_right, size: 20, color: _ink),
          ],
        ),
      ),
    );
  }
}