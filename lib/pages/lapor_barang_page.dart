import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/barang_service.dart';
import 'home_page.dart';
import 'sukses_page.dart';

class LaporBarangPage extends StatefulWidget {
  final Uint8List foto;
  const LaporBarangPage({super.key, required this.foto});

  @override
  State<LaporBarangPage> createState() => _LaporBarangPageState();
}

class _LaporBarangPageState extends State<LaporBarangPage> {
  static const _navy = Color(0xFF0B4F7C);
  static const _ink = Color(0xFF0F2A47);
  static const _bg = Color(0xFFEFF6FD);
  static const _bulan = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];
  static const _tipeList = [
    ('Kunci', Icons.vpn_key_outlined),
    ('Kartu', Icons.credit_card),
    ('Dompet', Icons.account_balance_wallet_outlined),
    ('Elektronik', Icons.devices_other_outlined),
    ('Aksesoris', Icons.work_outline),
    ('Perlengkapan Pribadi', Icons.backpack_outlined),
    ('Lainnya', Icons.category_outlined),
  ];

  final _namaC = TextEditingController();
  final _lokasiC = TextEditingController();
  final _detailC = TextEditingController();
  String _kategori = 'Hilang'; // Hilang / Temuan
  String? _tipe;
  DateTime? _waktu;
  bool _mengirim = false;

  bool get _hilang => _kategori == 'Hilang';

  @override
  void dispose() {
    _namaC.dispose();
    _lokasiC.dispose();
    _detailC.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) {
    final jam = d.hour.toString().padLeft(2, '0');
    final mnt = d.minute.toString().padLeft(2, '0');
    return '${d.day} ${_bulan[d.month - 1]} ${d.year}, $jam:$mnt';
  }

  Future<void> _pilihWaktu() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _waktu ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.now());
    if (!mounted) return;
    setState(() => _waktu =
        DateTime(d.year, d.month, d.day, t?.hour ?? 0, t?.minute ?? 0));
  }

  void _pesan(String t) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  /// Simpan laporan ke Firestore (koleksi "barang"), lalu tampilkan layar sukses.
  Future<void> _kirim() async {
    if (_mengirim) return;
    if (_namaC.text.trim().isEmpty ||
        _tipe == null ||
        _lokasiC.text.trim().isEmpty ||
        _waktu == null) {
      _pesan('Lengkapi nama, tipe, lokasi, dan waktu terlebih dahulu');
      return;
    }
    setState(() => _mengirim = true);
    try {
      await BarangService().tambah(
        nama: _namaC.text.trim(),
        kategori: _kategori,
        tipe: _tipe!,
        lokasi: _lokasiC.text.trim(),
        waktu: _waktu!,
        detail: _detailC.text.trim(),
        foto: widget.foto,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SuksesPage(
            pesan: 'LAPORAN BERHASIL DITAMBAHKAN!',
            // laporan baru langsung terlihat di "Baru-baru ini dilaporkan"
            tujuan: (_) => const HomeScreen(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _mengirim = false);
      _pesan(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  InputDecoration _dekor(String hint) => InputDecoration(
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF7FAFE),
        hintText: hint,
        hintStyle: GoogleFonts.sourceSans3(
            fontSize: 13, color: Colors.grey.shade500),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: _navy.withValues(alpha: 0.6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _navy, width: 1.5),
        ),
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 4, top: 12),
        child: Text(t,
            style: GoogleFonts.sourceSans3(
                fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
      );

  TextStyle get _isi => GoogleFonts.sourceSans3(fontSize: 15, color: _ink);

  Widget _dropdownKategori() => _popupDropdown(
        teks: _kategori,
        onSelected: (v) => setState(() => _kategori = v),
        itemBuilder: (_) => ['Hilang', 'Temuan']
            .map((e) => PopupMenuItem<String>(
                  value: e,
                  height: 36,
                  child: Row(
                    children: [
                      Expanded(child: Text(e, style: _isi)),
                      if (e == _kategori)
                        const Icon(Icons.check, size: 16, color: _navy),
                    ],
                  ),
                ))
            .toList(),
      );

  Widget _dropdownTipe() => _popupDropdown(
        teks: _tipe ?? 'Pilih Tipe',
        minWidth: 178,
        onSelected: (v) => setState(() => _tipe = v),
        itemBuilder: (_) => _tipeList
            .map((e) => PopupMenuItem<String>(
                  value: e.$1,
                  height: 34,
                  child: Row(
                    children: [
                      Icon(e.$2, size: 17, color: _navy),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          e.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.sourceSans3(
                            fontSize: e.$1.length > 12 ? 11.5 : 14.5,
                            fontWeight: e.$1 == _tipe
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _ink,
                          ),
                        ),
                      ),
                      if (e.$1 == _tipe)
                        const Icon(Icons.check, size: 15, color: _navy),
                    ],
                  ),
                ))
            .toList(),
      );

  Widget _popupDropdown({
    required String teks,
    required ValueChanged<String> onSelected,
    required List<PopupMenuEntry<String>> Function(BuildContext) itemBuilder,
    double minWidth = 0,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = math.max(constraints.maxWidth, minWidth);
        return PopupMenuButton<String>(
          onSelected: onSelected,
          color: const Color(0xFFF7FAFE),
          offset: const Offset(0, 48),
          constraints: BoxConstraints(minWidth: w, maxWidth: w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: _navy.withValues(alpha: 0.6)),
          ),
          itemBuilder: itemBuilder,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FAFE),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _navy.withValues(alpha: 0.6)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(teks, style: _isi),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down, size: 20, color: _ink),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(26, 16, 26, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _navy.withValues(alpha: 0.6)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(21),
                  child: Image.memory(widget.foto,
                      width: double.infinity, height: 235, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 20),

              _label('Nama Barang'),
              TextField(
                controller: _namaC,
                style: GoogleFonts.sourceSans3(fontSize: 14),
                decoration: _dekor('Masukkan Nama Barang...'),
              ),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Kategori'),
                        _dropdownKategori(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Tipe Barang'),
                        _dropdownTipe(),
                      ],
                    ),
                  ),
                ],
              ),

              _label(_hilang ? 'Lokasi Barang Hilang' : 'Lokasi Barang Temuan'),
              TextField(
                controller: _lokasiC,
                style: GoogleFonts.sourceSans3(fontSize: 14),
                decoration: _dekor('Masukkan Nama Lokasi...'),
              ),

              _label(_hilang ? 'Waktu Kehilangan' : 'Waktu Penemuan'),
              InkWell(
                onTap: _pilihWaktu,
                borderRadius: BorderRadius.circular(8),
                child: InputDecorator(
                  decoration: _dekor(''),
                  child: Text(
                    _waktu == null ? 'Pilih tanggal dan jam...' : _fmt(_waktu!),
                    style: GoogleFonts.sourceSans3(
                        fontSize: 14,
                        color: _waktu == null
                            ? Colors.grey.shade500
                            : Colors.black87),
                  ),
                ),
              ),

              _label('Detail Barang'),
              TextField(
                controller: _detailC,
                maxLines: 7,
                style: GoogleFonts.sourceSans3(fontSize: 14),
                decoration: _dekor('Warna, Merek, Fitur Unik...'),
              ),

              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _mengirim ? null : () => Navigator.maybePop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _ink,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: _navy),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22)),
                      ),
                      child: Text('Batal',
                          style: GoogleFonts.sourceSans3(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _mengirim ? null : _kirim,
                      icon: _mengirim
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.send_outlined, size: 18),
                      label: Text(_mengirim ? 'Mengirim...' : 'Kirim Laporan',
                          style: GoogleFonts.sourceSans3(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _navy,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: _navy.withValues(alpha: 0.7),
                        disabledForegroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}