import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../utils/format.dart';
import 'chart_data.dart';
import 'chart_frame.dart';

/// Omzet per bulan (grafik batang). Satu deret = gabungan; beberapa deret =
/// batang berkelompok per marketplace (maks. 3) dengan legenda.
/// Maks. [maxMonthlyPoints] bulan terakhir; nilai dari backend apa adanya.
class IkSalesBarChart extends StatelessWidget {
  const IkSalesBarChart({
    super.key,
    required this.series,
    this.height = 220,
    this.loading = false,
    this.error,
    this.onRetry,
    this.title = 'Omzet per bulan',
  });

  final List<IkChartSeries> series;
  final double height;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;

  /// Dipakai di label aksesibilitas.
  final String title;

  List<IkChartSeries> get _series => [
    for (final s in series.take(3))
      IkChartSeries(label: s.label, marketplace: s.marketplace, points: lastPoints(s.points, maxMonthlyPoints)),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final data = _series;
    final count = data.isEmpty ? 0 : data.first.points.length;
    final isEmpty = count == 0 || data.every((s) => s.points.every((p) => p.value == 0));
    return IkChartFrame(
      height: height,
      loading: loading,
      error: error,
      onRetry: onRetry,
      isEmpty: isEmpty,
      semanticsLabel: _semantics(data),
      header: data.length > 1
          ? IkChartLegend(entries: [for (final s in data) IkLegendEntry(label: s.label, color: s.color(c))])
          : null,
      builder: (context) => LayoutBuilder(
        builder: (context, box) {
          const leftReserved = 80.0;
          final maxValue = data.expand((s) => s.points).fold<int>(0, (m, p) => p.value > m ? p.value : m);
          final interval = IkChartStyle.niceInterval(maxValue);
          final plotWidth = box.maxWidth - leftReserved;
          final step = IkChartStyle.labelStep(count, plotWidth, slot: 44);
          final groupWidth = plotWidth / count;
          final k = data.length;
          final rodWidth = ((groupWidth * 0.6 - (k - 1) * 2) / k).clamp(4.0, 20.0);
          return BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: (maxValue / interval).ceil() * interval,
              gridData: IkChartStyle.grid(c, interval: interval),
              borderData: IkChartStyle.border(c),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: leftReserved,
                    interval: interval,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      meta: meta,
                      child: IkChartStyle.axisText(formatRupiahCompact(value.round()), c),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      // Label bulan terakhir selalu tampil; sisanya mengikuti langkah.
                      final show = i == count - 1 || (count - 1 - i) % step == 0;
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(show ? data.first.points[i].label : '', style: IkChartStyle.axis(c)),
                      );
                    },
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => c.surface,
                  tooltipBorder: IkChartStyle.tooltipBorder(c),
                  tooltipBorderRadius: IkChartStyle.tooltipRadius,
                  tooltipPadding: IkChartStyle.tooltipPadding,
                  maxContentWidth: 180,
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final s = data[rodIndex];
                    return BarTooltipItem(
                      '${s.label} · ${s.points[group.x].label}\n',
                      IkChartStyle.axis(c),
                      children: [TextSpan(text: formatRupiah(s.points[group.x].value), style: IkChartStyle.label(c))],
                    );
                  },
                ),
              ),
              barGroups: [
                for (var i = 0; i < count; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 2,
                    barRods: [
                      for (final s in data)
                        BarChartRodData(
                          toY: i < s.points.length ? s.points[i].value.toDouble() : 0,
                          color: s.color(c),
                          width: rodWidth,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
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

  String _semantics(List<IkChartSeries> data) {
    final parts = [
      for (final s in data) '${s.label}: ${s.points.map((p) => '${p.label} ${formatRupiah(p.value)}').join(', ')}',
    ];
    return 'Grafik batang $title. ${parts.join('. ')}.';
  }
}
