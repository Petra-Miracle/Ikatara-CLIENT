import 'package:flutter/widgets.dart';

import '../../../app/theme.dart';
import '../../marketplace.dart';

/// Batas titik per grafik supaya tetap terbaca di layar HP.
/// Harian maks. 31 titik (satu bulan), bulanan maks. 12 titik (satu tahun).
const int maxDailyPoints = 31;
const int maxMonthlyPoints = 12;

/// Satu titik data grafik.
///
/// Nilai SELALU berasal dari backend (integer rupiah / unit / stok). Widget
/// grafik hanya menggambar dan memformat; tidak menghitung omzet, rata-rata,
/// persentase, atau prediksi (AGENTS.md §9.2).
class IkChartPoint {
  const IkChartPoint({required this.label, required this.value, this.date});

  /// Label sumbu, mis. "Des" atau "12 Des".
  final String label;
  final int value;

  /// Wajib untuk grafik berbasis tanggal ([IkForecastChart]).
  final DateTime? date;
}

/// Satu deret data. Warna mengikuti entitas (marketplace), bukan urutan,
/// supaya filter tidak mengubah warna deret yang tersisa.
class IkChartSeries {
  const IkChartSeries({required this.label, required this.points, this.marketplace});

  final String label;

  /// null = gabungan semua marketplace (warna `seriesTotal`).
  final Marketplace? marketplace;
  final List<IkChartPoint> points;

  Color color(IkataraColors c) => marketplace?.dotColor(c) ?? c.seriesTotal;
}

/// Porsi omzet satu marketplace.
class IkShareSlice {
  const IkShareSlice({required this.marketplace, required this.value, this.sharePct, this.changePct});

  final Marketplace marketplace;
  final int value;

  /// Persen porsi dari backend; null = tidak ditampilkan sebagai angka.
  final double? sharePct;

  /// Perubahan dari bulan lalu (persen dari backend); null = belum ada pembanding.
  final double? changePct;
}

/// Satu baris grafik batang horizontal (produk terlaris).
class IkBarItem {
  const IkBarItem({required this.label, required this.value, this.valueLabel});

  final String label;
  final int value;

  /// Teks di ujung batang, mis. "12 terjual". null = [formatRupiah] dari [value].
  final String? valueLabel;
}

/// Ambil [max] titik terakhir (tanpa mengubah nilainya).
List<T> lastPoints<T>(List<T> points, int max) =>
    points.length <= max ? points : points.sublist(points.length - max);
