import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/item_barang.dart';
import 'auth_service.dart';
import 'notifikasi_service.dart';

class KlaimSaya {
  final String id;
  final String barangId;
  final String barangNama;
  final String foto;
  final String ciri;
  final String lokasi;
  final String status;
  final DateTime? kapan;
  final DateTime? dibuat;
  final List<String> bukti;
  final String infoPengambilan;
  final String alasanPenolakan;
  const KlaimSaya({
    required this.id,
    required this.barangId,
    required this.barangNama,
    required this.foto,
    required this.ciri,
    required this.lokasi,
    required this.status,
    required this.kapan,
    required this.dibuat,
    required this.bukti,
    this.infoPengambilan = '',
    this.alasanPenolakan = '',
  });
}

class KlaimService {
  final _col = FirebaseFirestore.instance.collection('barang');

  DateTime? _toDate(dynamic v) => v is Timestamp ? v.toDate() : null;

  Future<void> ajukan({
    required ItemBarang barang,
    required String ciri,
    required DateTime kapan,
    required String lokasi,
    required List<Uint8List> bukti,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Anda belum login');
    if (barang.id.isEmpty) throw Exception('Data barang tidak valid');
    if (barang.pemilikUid == user.uid) {
      throw Exception('Anda tidak dapat mengklaim laporan Anda sendiri');
    }

    final ref = _col.doc(barang.id);
    final snap = await ref.get();
    if (!snap.exists) {
      throw Exception('Data barang tidak ditemukan');
    }
    final data = snap.data() ?? {};
    final pengklaimAda = (data['pengklaimUid'] ?? '').toString().trim();
    final statusSaatIni = (data['status'] ?? '').toString().trim().toLowerCase();
    if (pengklaimAda.isNotEmpty && statusSaatIni != 'ditolak') {
      if (pengklaimAda == user.uid) {
        throw Exception('Anda sudah mengajukan klaim untuk barang ini');
      }
      throw Exception('Barang ini sedang dalam proses klaim pengguna lain');
    }

    final fotoBarang = (data['fotoBase64'] ?? '').toString();
    final buktiB64 = bukti.take(3).map(base64Encode).toList();
    final total =
        fotoBarang.length + buktiB64.fold<int>(0, (a, e) => a + e.length);
    if (total > 850 * 1024) {
      // batas dokumen Firestore = 1 MB
      throw Exception(
          'Total ukuran foto terlalu besar, kurangi jumlah foto bukti');
    }

    final profil = await AuthService().profilSaatIni();
    final nama = (profil?['nama'] ?? '').toString().trim();
    final nim =
        (profil?['nim'] ?? profil?['nomorInduk'] ?? '').toString().trim();

    await ref.update({
      'pengklaimUid': user.uid,
      'pengklaimNama':
          nama.isEmpty ? await AuthService().namaPengguna() : nama,
      'pengklaimNim': nim.isEmpty ? '-' : nim,
      'diklaimPada': FieldValue.serverTimestamp(),
      'tanggalKehilangan': Timestamp.fromDate(kapan),
      'lokasiKehilangan': lokasi,
      'keteranganKlaim': ciri,
      'buktiFoto': buktiB64,
      'status': 'menunggu',
      'infoPengambilan': '',
      'alasanPenolakan': '',
    });

    await NotifikasiService.buatUntukSaya(
      jenis: 'klaim',
      judul: 'Klaim Anda Berhasil Diajukan',
      isi: 'Klaim untuk ${barang.nama} menunggu verifikasi admin',
    );
  }

  /// Klaim yang saya ajukan (untuk tab KLAIM di Riwayat).
  Stream<List<KlaimSaya>> streamSaya() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return _col.where('pengklaimUid', isEqualTo: uid).snapshots().map((snap) {
      final now = DateTime.now();
      final docs = snap.docs.toList()
        ..sort((a, b) {
          final ta = _toDate(a.data()['diklaimPada']) ??
              _toDate(a.data()['dibuat']) ??
              now;
          final tb = _toDate(b.data()['diklaimPada']) ??
              _toDate(b.data()['dibuat']) ??
              now;
          return tb.compareTo(ta);
        });
      return docs.map((d) {
        final m = d.data();
        final buktiRaw = m['buktiFoto'] ?? m['buktiBase64'] ?? const [];
        return KlaimSaya(
          id: d.id,
          barangId: d.id,
          barangNama: (m['nama'] ?? '-').toString(),
          foto: (m['fotoBase64'] ?? '').toString(),
          ciri: (m['keteranganKlaim'] ?? '').toString(),
          lokasi: (m['lokasiKehilangan'] ?? '-').toString(),
          status: (m['status'] ?? 'menunggu').toString().toLowerCase(),
          kapan: _toDate(m['tanggalKehilangan']),
          dibuat: _toDate(m['diklaimPada']) ?? _toDate(m['dibuat']),
          bukti: buktiRaw is List
              ? buktiRaw
                  .map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList()
              : const [],
          infoPengambilan: (m['infoPengambilan'] ?? '').toString().trim(),
          alasanPenolakan: (m['alasanPenolakan'] ?? '').toString().trim(),
        );
      }).toList();
    });
  }
}