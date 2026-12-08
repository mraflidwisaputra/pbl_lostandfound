import 'package:flutter/material.dart';
import '../widgets/app_bottom_bar.dart';
import 'barang_page.dart';
import 'home_page.dart';
import 'profil_page.dart';
import 'riwayat_laporan_page.dart';
import 'riwayat_pesan_page.dart';

/// Kerangka halaman utama: satu bottom bar yang tetap diam, sementara
/// isi halaman berganti dengan transisi halus (fade).
/// index: 0 Beranda, 1 Barang, 2 Riwayat, 3 Pesan, 4 Profil
class MainShell extends StatefulWidget {
  final int indexAwal;
  final bool riwayatKlaim; // true = tab Riwayat langsung membuka KLAIM
  const MainShell({super.key, this.indexAwal = 0, this.riwayatKlaim = false});

  /// Pindah tab dari halaman lain (mis. dari Notifikasi).
  static void bukaTab(int index, {bool klaim = false}) =>
      MainShellState._aktif?.pilihTab(index, klaim: klaim);

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  static MainShellState? _aktif;
  static const _bg = Color(0xFFEFF6FD);

  late int _index = widget.indexAwal;
  late bool _klaim = widget.riwayatKlaim;
  final _dibuat = <int>{}; // halaman dibuat saat pertama dikunjungi
  final _riwayatKey = GlobalKey<RiwayatLaporanPageState>();

  @override
  void initState() {
    super.initState();
    _aktif = this;
    _dibuat.add(_index);
  }

  @override
  void dispose() {
    if (_aktif == this) _aktif = null;
    super.dispose();
  }

  void pilihTab(int i, {bool klaim = false}) {
    if (i == 2 && klaim) {
      _klaim = true;
      _riwayatKey.currentState?.gantiTab(true);
    }
    if (i == _index) return;
    setState(() {
      _index = i;
      _dibuat.add(i);
    });
  }

  Widget _halaman(int i) {
    switch (i) {
      case 0:
        return const HomeScreen();
      case 1:
        return const BarangPage();
      case 2:
        return RiwayatLaporanPage(key: _riwayatKey, tabKlaim: _klaim);
      case 3:
        return const RiwayatPesanPage();
      default:
        return const ProfilPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // tombol back dari tab lain kembali ke Beranda dulu
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) pilihTab(0);
      },
      child: Scaffold(
        backgroundColor: _bg,
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  for (var i = 0; i < 5; i++)
                    if (_dibuat.contains(i))
                      Positioned.fill(
                        key: ValueKey(i),
                        child: IgnorePointer(
                          ignoring: i != _index,
                          child: AnimatedOpacity(
                            opacity: i == _index ? 1 : 0,
                            duration: const Duration(milliseconds: 320),
                            curve: Curves.easeInOutCubic,
                            child: TickerMode(
                              enabled: i == _index,
                              child: _halaman(i),
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: AppBottomBar(currentIndex: _index, onTap: pilihTab),
            ),
          ],
        ),
      ),
    );
  }
}