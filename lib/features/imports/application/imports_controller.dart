import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/imports_repository.dart';

/// Riwayat impor laporan milik penjual.
class ImportHistoryController extends AsyncNotifier<List<ImportJob>> {
  @override
  Future<List<ImportJob>> build() async {
    if (ref.watch(currentUserProvider) == null) return const [];
    return ref.read(importsRepositoryProvider).list();
  }
}

final importHistoryProvider = AsyncNotifierProvider<ImportHistoryController, List<ImportJob>>(ImportHistoryController.new);

/// Alasan file ditolak sebelum dikirim (null = boleh dikirim).
String? checkReportFile(ReportFile file) {
  final lower = file.name.toLowerCase();
  if (lower.endsWith('.xls')) return 'Format .xls lama belum didukung. Simpan ulang sebagai .xlsx atau .csv.';
  if (!reportExtensions.any((e) => lower.endsWith('.$e'))) return 'Pilih file .csv atau .xlsx.';
  if (file.bytes.isEmpty) return 'File kosong.';
  if (file.bytes.length > maxReportBytes) return 'File terlalu besar (maks. 3 MB). Ekspor per bulan saja.';
  return null;
}

/// Field wajib yang belum dipetakan. Harga: cukup salah satu dari harga satuan / total.
List<String> missingImportFields(Map<String, String> mapping, List<ImportFieldInfo> fields) => [
      for (final f in fields)
        if (f.required && !mapping.containsKey(f.key)) f.label,
      if (!mapping.containsKey('unitPrice') && !mapping.containsKey('total')) 'Harga satuan atau Total harga produk',
    ];
