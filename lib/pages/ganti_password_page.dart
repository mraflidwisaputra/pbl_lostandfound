import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../widgets/wave_background.dart';
import 'main_shell.dart';
import 'sukses_page.dart';

class GantiPasswordPage extends StatefulWidget {
  const GantiPasswordPage({super.key});

  @override
  State<GantiPasswordPage> createState() => _GantiPasswordPageState();
}

class _GantiPasswordPageState extends State<GantiPasswordPage> {
  static const _navy = Color(0xFF0B4F7C);
  static const _ink = Color(0xFF0F2A47);

  final _baruC = TextEditingController();
  final _konfC = TextEditingController();
  bool _sembunyi1 = true;
  bool _sembunyi2 = true;
  bool _proses = false;

  @override
  void dispose() {
    _baruC.dispose();
    _konfC.dispose();
    super.dispose();
  }

  void _pesan(String t) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  /// Firebase meminta login ulang untuk operasi sensitif seperti ganti password.
  /// Jika itu terjadi, tanyakan password saat ini.
  Future<String?> _mintaPasswordLama() {
    var lama = '';
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Verifikasi Password Saat Ini',
            style: GoogleFonts.sourceSans3(
                fontWeight: FontWeight.w800, color: _ink)),
        content: TextField(
          obscureText: true,
          obscuringCharacter: '*',
          autofocus: true,
          cursorColor: _navy,
          style: const TextStyle(fontSize: 15, color: _ink),
          onChanged: (v) => lama = v,
          onSubmitted: (_) => Navigator.pop(ctx, lama),
          decoration: const InputDecoration(hintText: 'Password saat ini'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, lama),
              child: const Text('Lanjut')),
        ],
      ),
    );
  }

  Future<void> _konfirmasi() async {
    if (_proses) return;
    final baru = _baruC.text;
    if (baru.length < 6) {
      _pesan('Password minimal 6 karakter');
      return;
    }
    if (baru != _konfC.text) {
      _pesan('Konfirmasi password tidak sama');
      return;
    }

    setState(() => _proses = true);
    try {
      try {
        await AuthService().gantiPassword(baru);
      } on FirebaseAuthException catch (e) {
        if (e.code != 'requires-recent-login') rethrow;
        final lama = await _mintaPasswordLama();
        if (lama == null || lama.isEmpty) {
          if (mounted) setState(() => _proses = false);
          return;
        }
        await AuthService().gantiPassword(baru, passwordLama: lama);
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SuksesPage(
            pesan: 'PASSWORD ANDA BERHASIL DIUBAH !',
            tujuan: (_) => const MainShell(indexAwal: 4),
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _proses = false);
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        _pesan('Password saat ini salah');
      } else {
        _pesan(AuthService.pesanError(e));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _proses = false);
      _pesan(AuthService.pesanError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WaveBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(32, 40, 32, 44),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                            color: _navy.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 6)),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text('GANTI PASSWORD',
                              style: GoogleFonts.sourceSans3(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: _ink)),
                        ),
                        const SizedBox(height: 30),
                        _label('Masukkan Password Baru'),
                        _field(_baruC, _sembunyi1,
                            () => setState(() => _sembunyi1 = !_sembunyi1)),
                        const SizedBox(height: 12),
                        _label('Konfirmasi Password baru'),
                        _field(_konfC, _sembunyi2,
                            () => setState(() => _sembunyi2 = !_sembunyi2)),
                        const SizedBox(height: 24),
                        Center(
                          child: ElevatedButton.icon(
                            onPressed: _proses ? null : _konfirmasi,
                            icon: _proses
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.send_outlined, size: 17),
                            label: Text(_proses ? 'Memproses...' : 'Konfirmasi',
                                style: GoogleFonts.sourceSans3(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _navy,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor:
                                  _navy.withValues(alpha: 0.7),
                              disabledForegroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 26, vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: _ink),
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(t,
            style: GoogleFonts.sourceSans3(
                fontSize: 14, fontWeight: FontWeight.w700, color: _ink)),
      );

  Widget _field(TextEditingController c, bool sembunyi, VoidCallback toggle) {
    return TextField(
      controller: c,
      obscureText: sembunyi,
      obscuringCharacter: '*',
      cursorColor: _navy,
      // saat tersembunyi pakai font sistem agar karakter '*' selalu tampil jelas
      style: sembunyi
          ? const TextStyle(fontSize: 15, color: _ink, letterSpacing: 1.5)
          : GoogleFonts.sourceSans3(fontSize: 15, color: _ink),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFDCE9F8),
        hintText: 'Masukkan Password...',
        hintStyle: GoogleFonts.sourceSans3(
            fontSize: 14, color: const Color(0xFF6F7FA8)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        suffixIconConstraints:
            const BoxConstraints(minWidth: 40, minHeight: 40),
        suffixIcon: IconButton(
          icon: Icon(
              sembunyi
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 18,
              color: _ink),
          onPressed: toggle,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: _navy),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: _navy, width: 1.5),
        ),
      ),
    );
  }
}