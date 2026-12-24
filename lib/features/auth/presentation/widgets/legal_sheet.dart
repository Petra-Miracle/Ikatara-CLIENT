import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import 'package:forui/forui.dart';
import '../../../../core/widgets/ik_ui.dart';

enum LegalDoc { terms, privacy }

/// Ringkasan Syarat & Kebijakan Privasi, sesuai cara kerja sistem saat ini.
void showLegalSheet(BuildContext context, LegalDoc doc) {
  final (title, points) = switch (doc) {
    LegalDoc.terms => (
      'Syarat penggunaan',
      const [
        'Ikatara adalah prototipe untuk lomba. Toko yang terhubung memakai mode simulasi; tidak ada koneksi ke akun Shopee, Tokopedia, atau TikTok Shop asli.',
        'Aksi ke toko (stok, harga, pesanan) selalu menunggu persetujuanmu, kecuali aksi yang kamu izinkan lewat Aturan toko.',
        'Angka dan prediksi dihitung otomatis dan bisa keliru. Selalu periksa sebelum mengambil keputusan.',
        'Jangan unggah data yang bukan milikmu atau tanpa izin pemiliknya.',
      ],
    ),
    LegalDoc.privacy => (
      'Kebijakan privasi',
      const [
        'Yang kami simpan: nama, nama toko, email, dan kata sandi dalam bentuk acak (hash), tidak pernah dalam teks asli.',
        'Data pribadi pembeli (nama, alamat, nomor HP) di file laporan yang kamu unggah dibuang saat impor dan tidak disimpan.',
        'Data tokomu hanya bisa dilihat oleh akunmu dan tidak dijual atau dibagikan ke pihak lain.',
        'Email hanya dipakai untuk mengirim kode ganti kata sandi.',
      ],
    ),
  };
  showFSheet<void>(
    context: context,
    side: .btt,
    builder: (context) {
      final c = context.ikatara;
      return DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.l)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                for (final p in points)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('•  ', style: TextStyle(fontSize: 15, color: c.textSecondary)),
                        Expanded(
                          child: Text(p, style: TextStyle(fontSize: 15, color: c.textPrimary)),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: IkButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Mengerti')),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
