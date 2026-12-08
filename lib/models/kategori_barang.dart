import 'package:flutter/material.dart';

/// Daftar kategori (tipe barang) + ikonnya.
/// Dipakai di: form lapor barang, "Telusuri Kategori" di Beranda.
class KategoriBarang {
  static const daftar = <(String, IconData)>[
    ('Kunci', Icons.vpn_key_outlined),
    ('Kartu', Icons.credit_card),
    ('Dompet', Icons.account_balance_wallet_outlined),
    ('Elektronik', Icons.smartphone),
    ('Aksesoris', Icons.work_outline),
    ('Perlengkapan Pribadi', Icons.sanitizer_outlined),
    ('Lainnya', Icons.more_horiz),
  ];

  static IconData ikon(String label) {
    for (final k in daftar) {
      if (k.$1 == label) return k.$2;
    }
    return Icons.category_outlined;
  }
}