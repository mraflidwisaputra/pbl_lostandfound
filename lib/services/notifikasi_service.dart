import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Koleksi Firestore: notifikasi/{id}
///  untukUid, jenis, judul, isi, dibaca (bool), dibuat
///  jenis: "laporan" | "klaim" | "barang_ditemukan" | "pesan"
///
/// Aplikasi hanya membuat notifikasi UNTUK DIRI SENDIRI (mis. laporan diterima).
/// Notifikasi dari admin (klaim disetujui, dll.) ditulis oleh panel Laravel.
class NotifSaya {
  final String id;
  final String jenis;
  final String judul;
  final String isi;
  final DateTime? waktu;
  final bool dibaca;
  const NotifSaya({
    required this.id,
    required this.jenis,
    required this.judul,
    required this.isi,
    required this.waktu,
    required this.dibaca,
  });

  /// "3 Menit Yang lalu", "2 Jam Yang lalu", dst.
  String get waktuText {
    final t = waktu;
    if (t == null) return 'Baru saja';
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Baru saja';
    if (d.inMinutes < 60) return '${d.inMinutes} Menit Yang lalu';
    if (d.inHours < 24) return '${d.inHours} Jam Yang lalu';
    return '${d.inDays} Hari Yang lalu';
  }
}

class NotifikasiService {
  final _col = FirebaseFirestore.instance.collection('notifikasi');
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  /// Semua notifikasi saya, terbaru di atas.
  Stream<List<NotifSaya>> streamSaya() {
    final uid = _uid;
    if (uid.isEmpty) return Stream.value(const []);
    return _col.where('untukUid', isEqualTo: uid).snapshots().map((snap) {
      final now = DateTime.now();
      final docs = snap.docs.toList()
        ..sort((a, b) {
          final ta = _parseWaktu(a.data()['dibuat']) ?? now;
          final tb = _parseWaktu(b.data()['dibuat']) ?? now;
          return tb.compareTo(ta);
        });
      return docs.map((d) {
        final m = d.data();
        final dibacaVal = m['dibaca'];
        return NotifSaya(
          id: d.id,
          jenis: (m['jenis'] ?? '').toString(),
          judul: (m['judul'] ?? '').toString(),
          isi: (m['isi'] ?? '').toString(),
          waktu: _parseWaktu(m['dibuat']),
          dibaca: dibacaVal == true || dibacaVal == 1 || dibacaVal == 'true',
        );
      }).toList();
    });
  }

  /// Jumlah notifikasi yang belum dibaca (untuk titik merah di lonceng).
  Stream<int> streamBelumDibaca() {
    final uid = _uid;
    if (uid.isEmpty) return Stream.value(0);
    return _col
        .where('untukUid', isEqualTo: uid)
        .where('dibaca', isEqualTo: false)
        .snapshots()
        .map((s) => s.docs.length);
  }

  /// Tandai semua notifikasi saya sebagai sudah dibaca.
  Future<void> tandaiSemuaDibaca() async {
    final uid = _uid;
    if (uid.isEmpty) return;
    try {
      final snap = await _col
          .where('untukUid', isEqualTo: uid)
          .where('dibaca', isEqualTo: false)
          .get();
      if (snap.docs.isEmpty) return;
      final batch = FirebaseFirestore.instance.batch();
      for (final d in snap.docs) {
        batch.update(d.reference, {'dibaca': true});
      }
      await batch.commit();
    } catch (_) {
      // gagal menandai tidak perlu mengganggu pengguna
    }
  }

  static DateTime? _parseWaktu(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    return null;
  }

  /// Buat notifikasi untuk diri sendiri. Kegagalan diabaikan agar tidak
  /// menggagalkan proses utama (mis. kirim laporan).
  static Future<void> buatUntukSaya({
    required String jenis,
    required String judul,
    required String isi,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('notifikasi').add({
        'untukUid': uid,
        'jenis': jenis,
        'judul': judul,
        'isi': isi,
        'dibaca': false,
        'dibuat': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}