import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../marketplace.dart';
import '../../utils/format.dart';
import 'chart_data.dart';
import 'chart_frame.dart';

/// Produk terlaris sebagai batang horizontal (peringkat 1 di atas). Nama
/// produk di kiri, nilai di ujung batang. Urutan & nilai dari backend.
class IkTopProductsBar extends StatelessWidget {
  const IkTopProductsBar({
    super.key,
    required this.items,
    this.marketplace,
    this.maxItems = 5,
    this.rowHeight = 44,
    this.loading = false,
    this.error,
    this.onRetry,
    this.title = 'Produk terlaris',
  });

  final List<IkBarItem> items;

  /// Warna batang mengikuti marketplace; null = gabungan.
  final Marketplace? marketplace;
  final int maxItems;
  final double rowHeight;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final data = items.take(maxItems).toList();
    final color = marketplace?.dotColor(c) ?? c.primary;
    final height = rowHeight * (data.isEmpty ? 3 : data.length);
    String valueText(IkBarItem i) => i.valueLabel ?? formatRupiah(i.value);
    final maxValue = data.isEmpty ? 0 : data.map((i) => i.value).reduce((a, b) => a > b ? a : b);
    return IkChartFrame(
      height: height,
      loading: loading,
      error: error,
      onRetry: onRetry,
      isEmpty: data.isEmpty || maxValue <= 0,
      emptyMessage: 'Belum ada produk terjual di periode ini.',
      semanticsLabel:
          '$title. ${[for (final (n, i) in data.indexed) 'Peringkat ${n + 1} ${i.label}, ${valueText(i)}'].join('. ')}.',
      builder: (context) => LayoutBuilder(
        builder: (context, box) {
          // Kolom nama ±40% lebar; batang + label nilai di sisanya.
          final nameWidth = (box.maxWidth * 0.4).clamp(96.0, 180.0);
          // Ukur label nilai supaya tidak menimpa batang (tampilan saja).
          final scaler = MediaQuery.textScalerOf(context);
          Size measure(String t) =>
              (TextPainter(text: TextSpan(text: t, style: DefaultTextStyle.of(context).style.merge(IkChartStyle.label(c))), textDirection: TextDirection.ltr, textScaler: scaler)
                    ..layout())
                  .size;
          final sizes = [for (final i in data) measure(valueText(i))];
          final labelRoom = sizes.fold<double>(0, (m, s) => s.width > m ? s.width : m) + 12;
          final plot = (box.maxWidth - nameWidth).clamp(labelRoom + 40, double.infinity);
          final maxY = maxValue * plot / (plot - labelRoom);
          return BarChart(
            BarChartData(
              // Diputar 90° searah jarum jam: batang tumbuh ke kanan, x=0 di atas.
              rotationQuarterTurns: 1,
              alignment: BarChartAlignment.spaceAround,
              // Ruang di ujung untuk label nilai (tampilan saja).
              maxY: maxY,
              minY: 0,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              barTouchData: const BarTouchData(enabled: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: const AxisTitles(),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: nameWidth,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      meta: meta,
                      child: SizedBox(
                        width: nameWidth - 8,
                        child: Text(
                          data[value.toInt()].label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: IkChartStyle.label(c, weight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              barGroups: [
                for (final (n, i) in data.indexed)
                  BarChartGroupData(
                    x: n,
                    barRods: [
                      BarChartRodData(
                        toY: i.value.toDouble(),
                        color: color,
                        width: 14,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        label: BarChartRodLabel(
                          show: true,
                          text: valueText(i),
                          style: IkChartStyle.label(c),
                          // Pusat label digeser ke luar ujung batang sejauh setengah lebarnya.
                          offset: Offset(0, 6 + (sizes[n].width - sizes[n].height) / 2),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
