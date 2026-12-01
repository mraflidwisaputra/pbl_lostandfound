import 'package:flutter/material.dart';
import '../pages/notifikasi_page.dart';
import '../services/notifikasi_service.dart';

/// Tombol lonceng notifikasi (pojok kanan atas halaman utama).
/// Titik merah muncul hanya jika ada notifikasi yang belum dibaca.
class NotifBell extends StatefulWidget {
  const NotifBell({super.key});

  @override
  State<NotifBell> createState() => _NotifBellState();
}

class _NotifBellState extends State<NotifBell> {
  static const _navy = Color(0xFF0B4F7C);

  // dibuat sekali agar tidak berlangganan ulang setiap rebuild
  late final Stream<int> _stream = NotifikasiService().streamBelumDibaca();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const NotifikasiPage()),
      ),
      child: StreamBuilder<int>(
        stream: _stream,
        builder: (context, snap) {
          final jumlah = snap.data ?? 0;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _navy.withValues(alpha: 0.4)),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 6,
                        offset: const Offset(0, 2)),
                  ],
                ),
                child: const Icon(Icons.notifications_none, color: _navy),
              ),
              if (jumlah > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    constraints:
                        const BoxConstraints(minWidth: 16, minHeight: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        color: Colors.red, shape: BoxShape.circle),
                    child: Text(
                      jumlah > 9 ? '9+' : '$jumlah',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}