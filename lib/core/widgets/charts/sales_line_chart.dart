import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../utils/format.dart';
import 'chart_data.dart';
import 'chart_frame.dart';

/// Omzet harian (grafik garis), satu atau beberapa deret (maks. 4: gabungan +
/// 3 marketplace). Maks. [maxDailyPoints] titik; nilai dari backend apa adanya.
/// Satu sumbu-y saja (tidak ada sumbu ganda).
class IkSalesLineChart extends StatelessWidget {
  const IkSalesLineChart({
    super.key,
    required this.series,
    this.height = 220,
    this.loading = false,
    this.error,
    this.onRetry,
    this.title = 'Omzet harian',
  });

  final List<IkChartSeries> series;
  final double height;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  final String title;

  List<IkChartSeries> get _series => [
    for (final s in series.take(4))
      IkChartSeries(label: s.label, marketplace: s.marketplace, points: lastPoints(s.points, maxDailyPoints)),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final data = _series;
    final count = data.isEmpty ? 0 : data.map((s) => s.points.length).reduce((a, b) => a > b ? a : b);
    final isEmpty = count == 0 || data.every((s) => s.points.every((p) => p.value == 0));
    final labels = count == 0 ? const <IkChartPoint>[] : data.firstWhere((s) => s.points.length == count).points;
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
          final step = IkChartStyle.labelStep(count, box.maxWidth - leftReserved, slot: 64);
          return LineChart(
            LineChartData(
              minX: 0,
              maxX: (count - 1).toDouble().clamp(1, double.infinity),
              minY: 0,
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
                    interval: 1,
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      final show = value == i && i < count && i % step == 0;
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(show ? labels[i].label : '', style: IkChartStyle.axis(c)),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                getTouchedSpotIndicator: (bar, indexes) => [
                  for (final _ in indexes)
                    TouchedSpotIndicatorData(
                      FlLine(color: c.textSecondary, strokeWidth: 1),
                      FlDotData(
                        getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                          radius: 5,
                          color: bar.color ?? c.seriesTotal,
                          strokeWidth: 2,
                          strokeColor: c.surface,
                        ),
                      ),
                    ),
                ],
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => c.surface,
                  tooltipBorder: IkChartStyle.tooltipBorder(c),
                  tooltipBorderRadius: IkChartStyle.tooltipRadius,
                  tooltipPadding: IkChartStyle.tooltipPadding,
                  maxContentWidth: 200,
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  getTooltipItems: (spots) => [
                    for (final (n, spot) in spots.indexed)
                      LineTooltipItem(
                        '${n == 0 ? '${labels[spot.x.toInt()].label}\n' : ''}${data[spot.barIndex].label} ',
                        IkChartStyle.axis(c),
                        textAlign: TextAlign.start,
                        children: [
                          TextSpan(
                            text: formatRupiah(data[spot.barIndex].points[spot.x.toInt()].value),
                            style: IkChartStyle.label(c),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              lineBarsData: [
                for (final s in data)
                  LineChartBarData(
                    spots: [for (final (i, p) in s.points.indexed) FlSpot(i.toDouble(), p.value.toDouble())],
                    color: s.color(c),
                    barWidth: 2,
                    isStrokeCapRound: true,
                    isStrokeJoinRound: true,
                    // Titik hanya untuk data tunggal (≥8px), deret harian cukup garis.
                    dotData: FlDotData(
                      show: s.points.length == 1,
                      getDotPainter: (spot, percent, bar, index) =>
                          FlDotCirclePainter(radius: 4, color: s.color(c), strokeWidth: 0),
                    ),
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
      for (final s in data)
        if (s.points.isNotEmpty)
          '${s.label}: ${s.points.first.label} ${formatRupiah(s.points.first.value)} sampai '
              '${s.points.last.label} ${formatRupiah(s.points.last.value)}',
    ];
    return 'Grafik garis $title, ${data.isEmpty ? 0 : data.first.points.length} hari. ${parts.join('. ')}.';
  }
}
