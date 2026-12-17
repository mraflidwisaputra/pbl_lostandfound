import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Struktur Firestore (disinkronkan dengan PesanController Laravel):
///  chats/{chatId}
///    userIds [uidA, uidB], namaUsers {uid: nama}, barangId, namaBarang,
///    pesanTerakhir, waktuTerakhir, pengirimTerakhirUid, dibaca {uid: bool}
///  chats/{chatId}/pesan/{id}
///    teks, pengirimUid, pengirimNama, waktu, dibaca (bool)
class PesanChat {
  final String id;
  final String teks;
  final bool dariSaya;
  const PesanChat(
      {required this.id, required this.teks, required this.dariSaya});
}

class RingkasanChat {
  final String chatId;
  final String lawanUid;
  final String lawanNama;
  final String barangId;
  final String barangNama;
  final String pesanTerakhir;
  final String status; // "Terkirim" / "Dibaca" / "5 Menit Yang lalu"
  final bool belumDibaca;
  final DateTime? waktu;
  const RingkasanChat({
    required this.chatId,
    required this.lawanUid,
    required this.lawanNama,
    required this.barangId,
    required this.barangNama,
    required this.pesanTerakhir,
    required this.status,
    required this.belumDibaca,
    required this.waktu,
  });
}

class ChatService {
  final _db = FirebaseFirestore.instance;
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  /// Id percakapan tetap untuk pasangan (barang + dua pengguna).
  static String idChat(String barangId, String uidA, String uidB) {
    final u = [uidA, uidB]..sort();
    return '${barangId}_${u[0]}_${u[1]}';
  }

  /// Jika Admin Laravel sudah lebih dulu membuat chat (ID acak) untuk [barangId],
  /// pakai ID tersebut agar tidak membuat dua ruang chat terpisah.
  Future<String> cariAtauBuatIdChat({
    required String barangId,
    required String myUid,
    required String lawanUid,
  }) async {
    try {
      final snap = await _db
          .collection('chats')
          .where('userIds', arrayContains: myUid)
          .get();
      for (final d in snap.docs) {
        if ((d.data()['barangId'] ?? '').toString() == barangId) {
          return d.id;
        }
      }
    } catch (_) {}
    return idChat(barangId, myUid, lawanUid);
  }

  Stream<List<PesanChat>> streamPesan(String chatId) {
    final uid = _uid;
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('pesan')
        .orderBy('waktu')
        .snapshots()
        .map((s) => s.docs.map((d) {
              final m = d.data();
              return PesanChat(
                id: d.id,
                teks: (m['teks'] ?? '').toString(),
                dariSaya: m['pengirimUid'] == uid,
              );
            }).toList());
  }

  Future<void> kirim({
    required String chatId,
    required String lawanUid,
    required String lawanNama,
    required String barangId,
    required String barangNama,
    required String namaSaya,
    required String teks,
  }) async {
    final uid = _uid;
    if (uid.isEmpty) throw Exception('Anda belum login');
    final chatRef = _db.collection('chats').doc(chatId);
    final batch = _db.batch();

    final peserta = <String>[
      uid,
      if (lawanUid.isNotEmpty && lawanUid != uid) lawanUid,
    ];
    final namaUsers = <String, String>{
      uid: namaSaya,
      if (lawanUid.isNotEmpty && lawanUid != uid) lawanUid: lawanNama,
    };
    final dibacaMap = <String, bool>{
      uid: true,
      if (lawanUid.isNotEmpty && lawanUid != uid) lawanUid: false,
    };

    // dokumen percakapan dibuat/diperbarui sesuai skema PesanController Laravel
    batch.set(
        chatRef,
        {
          'userIds': peserta,
          'namaUsers': namaUsers,
          'barangId': barangId,
          'namaBarang': barangNama,
          'pesanTerakhir': teks,
          'waktuTerakhir': FieldValue.serverTimestamp(),
          'pengirimTerakhirUid': uid,
          'dibaca': dibacaMap,
        },
        SetOptions(merge: true));
    batch.set(chatRef.collection('pesan').doc(), {
      'teks': teks,
      'pengirimUid': uid,
      'pengirimNama': namaSaya,
      'waktu': FieldValue.serverTimestamp(),
      'dibaca': false,
    });
    await batch.commit();
  }

  /// Tandai percakapan & pesan masuk sudah dibaca oleh saya.
  Future<void> tandaiDibaca(String chatId) async {
    final uid = _uid;
    if (uid.isEmpty) return;
    final chatRef = _db.collection('chats').doc(chatId);
    try {
      await chatRef.update({'dibaca.$uid': true});
    } catch (_) {
      // percakapan belum ada (belum ada pesan) -> abaikan
      return;
    }
    try {
      final unread = await chatRef
          .collection('pesan')
          .where('dibaca', isEqualTo: false)
          .get();
      final batch = _db.batch();
      var ada = false;
      for (final d in unread.docs) {
        if ((d.data()['pengirimUid'] ?? '') != uid) {
          batch.update(d.reference, {'dibaca': true});
          ada = true;
        }
      }
      if (ada) await batch.commit();
    } catch (_) {
      // abaikan jika tidak diizinkan oleh rule
    }
  }

  Stream<List<RingkasanChat>> streamDaftar() {
    final uid = _uid;
    if (uid.isEmpty) return Stream.value(const []);
    return _db
        .collection('chats')
        .where('userIds', arrayContains: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => _ringkas(d, uid)).toList();
      final now = DateTime.now();
      list.sort((a, b) => (b.waktu ?? now).compareTo(a.waktu ?? now));
      return list;
    });
  }

  RingkasanChat _ringkas(
      QueryDocumentSnapshot<Map<String, dynamic>> d, String uid) {
    final m = d.data();
    final peserta = List<String>.from(m['userIds'] ?? const []);
    final lawanUid = peserta.firstWhere((e) => e != uid, orElse: () => '');
    final namaUsers = m['namaUsers'] as Map?;
    final namaRaw = (namaUsers?[lawanUid] ?? '').toString().trim();
    final nama = namaRaw.isNotEmpty ? namaRaw : 'Admin';
    final waktu = (m['waktuTerakhir'] as Timestamp?)?.toDate();
    final dibaca = (m['dibaca'] as Map?) ?? const {};
    final dariSaya = (m['pengirimTerakhirUid'] ?? '') == uid;

    String status;
    var belum = false;
    if (dariSaya) {
      final terbacaLawan = lawanUid.isNotEmpty && dibaca[lawanUid] == true;
      status = terbacaLawan ? 'Dibaca' : 'Terkirim';
    } else {
      status = _lalu(waktu);
      belum = dibaca[uid] != true;
    }

    return RingkasanChat(
      chatId: d.id,
      lawanUid: lawanUid,
      lawanNama: nama,
      barangId: (m['barangId'] ?? '').toString(),
      barangNama: (m['namaBarang'] ?? '').toString(),
      pesanTerakhir: (m['pesanTerakhir'] ?? '').toString(),
      status: status,
      belumDibaca: belum,
      waktu: waktu,
    );
  }

  static String _lalu(DateTime? t) {
    if (t == null) return 'Baru saja';
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Baru saja';
    if (d.inMinutes < 60) return '${d.inMinutes} Menit Yang lalu';
    if (d.inHours < 24) return '${d.inHours} Jam Yang lalu';
    return '${d.inDays} Hari Yang lalu';
  }
}
