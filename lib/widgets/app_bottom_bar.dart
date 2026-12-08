import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'upload_dialog.dart';

/// Bottom bar bersama. Sorotan (pil) bergeser halus ke menu yang dipilih.
/// index: 0 Beranda, 1 Barang, 2 Riwayat, 3 Pesan, 4 Profil
/// Perpindahan halaman diatur oleh MainShell lewat [onTap].
class AppBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const AppBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _navy = Color(0xFF0B4F7C);
  static const _sorot = Color(0xFFC9D3F5);
  static const _menu = <(IconData, String)>[
    (Icons.home_outlined, 'BERANDA'),
    (Icons.receipt_long_outlined, 'BARANG'),
    (Icons.assignment_outlined, 'RIWAYAT'),
    (Icons.chat_bubble_outline, 'PESAN'),
    (Icons.person_outline, 'PROFIL'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 52,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                    color: _navy.withValues(alpha: 0.55), width: 1.2),
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  final lebar = c.maxWidth / _menu.length;
                  return TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: currentIndex.toDouble()),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeInOutCubic,
                    builder: (context, pos, _) {
                      return Stack(
                        children: [
                          // pil sorotan kapsul yang meluncur halus mengikuti tab
                          Positioned(
                            left: pos * lebar,
                            top: 0,
                            bottom: 0,
                            width: lebar,
                            child: Container(
                              decoration: BoxDecoration(
                                color: _sorot,
                                borderRadius: BorderRadius.circular(22),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: Row(
                              children: [
                                for (var i = 0; i < _menu.length; i++)
                                  SizedBox(
                                    width: lebar,
                                    child: _item(i),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => showUploadDialog(context),
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: _navy,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 6,
                      offset: const Offset(0, 2)),
                ],
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 28),
            ),
          ),
        ],
      ),
    );
  }

  Widget _item(int i) {
    final aktif = currentIndex == i;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(i),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: aktif ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              child: Icon(_menu[i].$1, size: 20, color: _navy),
            ),
            Text(
              _menu[i].$2,
              textAlign: TextAlign.center,
              style: GoogleFonts.sourceSans3(
                  fontSize: 10,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: _navy),
            ),
          ],
        ),
      ),
    );
  }
}