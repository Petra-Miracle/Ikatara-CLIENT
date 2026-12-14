import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../utils/format.dart';
import 'chart_data.dart';
import 'chart_frame.dart';

/// Prediksi stok habis (AGENTS.md Alur 6): stok tercatat (garis utuh) +
/// perkiraan stok dari backend (garis putus-putus), dengan penanda
/// "Mulai produksi" dan "Perkiraan habis".
///
/// Semua titik, tanggal, dan [basisLabel] berasal dari `services/forecast.ts`.
/// Grafik tidak menghitung laju atau tanggal sendiri. Selalu memuat kata
/// "Perkiraan" + dasar hitungannya (§11.1 no. 10).
class IkForecastChart extends StatelessWidget {
  const IkForecastChart({
    super.key,
    required this.history,
    required this.projection,
    required this.basisLabel,
    this.startBy,
    this.stockoutDate,
    this.late = false,
    this.unit = 'stok',
    this.showBasis = true,
    this.height = 200,
    this.loading = false,
    this.error,
    this.onRetry,
  });

  /// Stok tercatat per tanggal (wajib `date`).
  final List<IkChartPoint> history;

  /// Perkiraan stok per tanggal dari backend (wajib `date`). Biasanya dimulai
  /// dari titik terakhir [history].
  final List<IkChartPoint> projection;

  /// Mis. "rata-rata 14 hari terakhir".
  final String basisLabel;
  final DateTime? startBy;
  final DateTime? stockoutDate;

  /// true bila backend menyatakan produksi sudah terlambat.
  final bool late;
  final String unit;

  /// false bila dasar hitungan sudah tampil di luar grafik (mis. ForecastCard).
  final bool showBasis;
  final double height;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final hist = lastPoints(history.where((p) => p.date != null).toList(), maxDailyPoints);
    final proj = lastPoints(projection.where((p) => p.date != null).toList(), maxDailyPoints);
    final all = [...hist, ...proj];
    final isEmpty = all.isEmpty;
    final origin = isEmpty ? DateTime(2000) : all.map((p) => _day(p.date!)).reduce((a, b) => a.isBefore(b) ? a : b);
    // Posisi-x = urutan hari kalender (koordinat gambar, bukan perhitungan bisnis).
    double x(DateTime d) => _day(d).difference(origin).inDays.toDouble();
    final xs = [for (final p in all) x(p.date!), if (startBy != null) x(startBy!), if (stockoutDate != null) x(stockoutDate!)];
    final minX = xs.isEmpty ? 0.0 : xs.reduce((a, b) => a < b ? a : b);
    final maxX = xs.isEmpty ? 1.0 : xs.reduce((a, b) => a > b ? a : b);
    final startLabel = late ? 'Mulai produksi (terlambat)' : 'Mulai produksi';

    return IkChartFrame(
      height: height,
      loading: loading,
      error: error,
      onRetry: onRetry,
      isEmpty: isEmpty,
      emptyMessage: 'Belum cukup data penjualan untuk perkiraan.',
      semanticsLabel: [
        'Grafik perkiraan $unit, $basisLabel.',
        if (hist.isNotEmpty) 'Stok tercatat ${hist.last.value} pada ${formatDayMonth(hist.last.date!)}.',
        if (stockoutDate != null) 'Perkiraan habis ${formatDayMonth(stockoutDate!)}.',
        if (startBy != null) '$startLabel ${formatDayMonth(startBy!)}.',
      ].join(' '),
      header: IkChartLegend(
        entries: [
          if (hist.isNotEmpty) IkLegendEntry(label: 'Stok tercatat', color: c.seriesTotal),
          IkLegendEntry(label: 'Perkiraan', color: c.forecast, dashed: true),
        ],
      ),
      footer: showBasis ? Text('Perkiraan, berdasarkan $basisLabel.', style: IkChartStyle.axis(c)) : null,
      builder: (context) => LayoutBuilder(
        builder: (context, box) {
          const leftReserved = 40.0;
          final top = all.fold<int>(0, (m, p) => p.value > m ? p.value : m);
          final yInterval = IkChartStyle.niceInterval(top < 4 ? 4 : top).clamp(1, double.infinity).roundToDouble();
          final maxY = ((top / yInterval).floor() + 1) * yInterval;
          final span = (maxX - minX).clamp(1, double.infinity);
          final dayStep = IkChartStyle.labelStep(span.toInt() + 1, box.maxWidth - leftReserved, slot: 64);
          VerticalLine marker(DateTime d, String text, Alignment align) => VerticalLine(
            x: x(d),
            color: c.textSecondary,
            strokeWidth: 1,
            dashArray: const [4, 4],
            label: VerticalLineLabel(
              show: true,
              alignment: align,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              style: IkChartStyle.label(c),
              labelResolver: (_) => text,
            ),
          );
          return LineChart(
            LineChartData(
              minX: minX,
              maxX: maxX == minX ? minX + 1 : maxX,
              minY: 0,
              maxY: maxY,
              clipData: const FlClipData.none(),
              gridData: IkChartStyle.grid(c, interval: yInterval),
              borderData: IkChartStyle.border(c),
              extraLinesData: ExtraLinesData(
                verticalLines: [
                  if (startBy != null) marker(startBy!, startLabel, Alignment.topRight),
                  if (stockoutDate != null) marker(stockoutDate!, 'Perkiraan habis', Alignment.bottomLeft),
                ],
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: leftReserved,
                    interval: yInterval,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      meta: meta,
                      child: IkChartStyle.axisText('${value.toInt()}', c),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: dayStep.toDouble(),
                    minIncluded: false,
                    maxIncluded: false,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(
                        formatDayMonth(origin.add(Duration(days: value.round()))),
                        style: IkChartStyle.axis(c),
                      ),
                    ),
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => c.surface,
                  tooltipBorder: IkChartStyle.tooltipBorder(c),
                  tooltipBorderRadius: IkChartStyle.tooltipRadius,
                  tooltipPadding: IkChartStyle.tooltipPadding,
                  maxContentWidth: 200,
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  getTooltipItems: (spots) => [
                    for (final s in spots)
                      LineTooltipItem(
                        '${formatDayMonth(origin.add(Duration(days: s.x.round())))}\n',
                        IkChartStyle.axis(c),
                        children: [
                          TextSpan(
                            text: '${s.barIndex == 0 ? '' : 'Perkiraan '}${s.y.round()} $unit',
                            style: IkChartStyle.label(c),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [for (final p in hist) FlSpot(x(p.date!), p.value.toDouble())],
                  color: c.seriesTotal,
                  barWidth: 2,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                ),
                LineChartBarData(
                  spots: [for (final p in proj) FlSpot(x(p.date!), p.value.toDouble())],
                  color: c.forecast,
                  barWidth: 2,
                  dashArray: const [6, 4],
                  dotData: const FlDotData(show: false),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
}
