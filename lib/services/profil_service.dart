import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Koleksi Firestore: users/{uid}
///  nama, email, nomorInduk (NIM/NIP), jurusan, prodi, jabatan, status,
///  noTelp, fotoBase64, role (mahasiswa | dosen | staff - dipakai internal)
///
/// Data profil diisi oleh admin (panel Laravel). Pengguna hanya boleh
/// mengubah foto profilnya sendiri (field fotoBase64).
class ProfilPengguna {
  final String uid;
  final String nama;
  final String nomorInduk;
  final String email;
  final String jurusan;
  final String prodi;
  final String jabatan;
  final String status;
  final String noTelp;
  final String role;
  final String foto; // teks base64, kosong jika belum ada
  final List<(String, String)> tambahan;

  const ProfilPengguna({
    required this.uid,
    required this.nama,
    required this.nomorInduk,
    required this.email,
    required this.jurusan,
    required this.prodi,
    required this.jabatan,
    required this.status,
    required this.noTelp,
    required this.role,
    required this.foto,
    this.tambahan = const [],
  });

  Uint8List? get fotoBytes {
    if (foto.isEmpty) return null;
    try {
      return base64Decode(foto);
    } catch (_) {
      return null;
    }
  }
}

class ProfilService {
  final _col = FirebaseFirestore.instance.collection('users');

  /// Profil saya, otomatis ter-update saat datanya berubah.
  Stream<ProfilPengguna?> streamSaya() {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return Stream.value(null);

    return _col.doc(u.uid).snapshots().map((d) {
      final m = d.data() ?? <String, dynamic>{};
      String s(String k) => (m[k] ?? '').toString().trim();

      final nama = s('nama').isNotEmpty
          ? s('nama')
          : ((u.displayName ?? '').isNotEmpty
              ? u.displayName!
              : (u.email ?? 'Pengguna').split('@').first);

      final nomor = s('nomorInduk').isNotEmpty
          ? s('nomorInduk')
          : (s('nim').isNotEmpty ? s('nim') : s('nip'));

      final extraRaw = m['dataTambahan'];
      final tambahan = <(String, String)>[];
      if (extraRaw is Map) {
        for (final entry in extraRaw.entries) {
          final k = entry.key.toString().trim();
          final v = (entry.value ?? '').toString().trim();
          if (k.isNotEmpty && v.isNotEmpty && v != '-') {
            tambahan.add((k, v));
          }
        }
      }

      return ProfilPengguna(
        uid: u.uid,
        nama: nama,
        nomorInduk: nomor,
        email: s('email').isNotEmpty ? s('email') : (u.email ?? '-'),
        jurusan: s('jurusan'),
        prodi: s('prodi'),
        jabatan: s('jabatan'),
        status: s('status'),
        noTelp: s('noTelp').isNotEmpty
            ? s('noTelp')
            : (s('telepon').isNotEmpty ? s('telepon') : s('noHp')),
        role: s('role').isNotEmpty ? s('role').toLowerCase() : 'mahasiswa',
        foto: s('fotoBase64'),
        tambahan: tambahan,
      );
    });
  }

  /// Simpan foto profil baru (sudah diperkecil oleh pemanggil).
  Future<void> ubahFoto(Uint8List bytes) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw Exception('Anda belum login');
    if (bytes.lengthInBytes > 200 * 1024) {
      throw Exception('Ukuran foto terlalu besar, pilih foto lain');
    }
    try {
      await _col.doc(u.uid).update({'fotoBase64': base64Encode(bytes)});
    } on FirebaseException catch (e) {
      if (e.code == 'not-found') {
        throw Exception('Profil Anda belum terdaftar, hubungi admin');
      }
      rethrow;
    }
  }
}