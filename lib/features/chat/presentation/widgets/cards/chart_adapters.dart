import '../../../../../core/utils/format.dart';
import '../../../../../core/widgets/charts/chart_data.dart';
import '../../../data/chat_models.dart';

// Pengubah data kartu (dari backend) → titik grafik. Hanya memformat label;
// nilai diteruskan apa adanya.

List<IkChartPoint> dailyChartPoints(List<DailyRevenuePoint> daily) => [
  for (final d in daily) IkChartPoint(label: formatDayMonth(d.date), value: d.revenue, date: d.date),
];

List<IkChartPoint> monthlyChartPoints(List<MonthlyRevenuePoint> monthly) => [
  for (final m in monthly) IkChartPoint(label: m.label, value: m.revenue),
];

/// Catatan bulan berjalan, mis. "Des dihitung sampai hari ini." null bila tidak ada.
String? partialMonthNote(List<MonthlyRevenuePoint> monthly) {
  final partial = monthly.where((m) => m.partial).toList();
  return partial.isEmpty ? null : '${partial.last.label} dihitung sampai hari ini.';
}

/// Keterangan perubahan per marketplace untuk daftar porsi omzet.
String marketplaceChangeDetail(MarketplaceRevenue row) {
  final pct = formatPercentChange(row.changePct);
  return pct == null ? 'Belum ada pembanding' : '$pct dari bulan lalu';
}
