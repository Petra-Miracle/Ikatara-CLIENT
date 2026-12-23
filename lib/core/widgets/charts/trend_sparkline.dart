import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../marketplace.dart';
import 'chart_data.dart';

/// Garis kecil arah tren (tanpa sumbu) di kartu tren. Angka dan teks indikator
/// (mis. "naik 40% dalam 30 hari") dari backend; garis hanya pendukung visual,
/// jadi [semanticsLabel] wajib berisi indikator tersebut.
class IkTrendSparkline extends StatelessWidget {
  const IkTrendSparkline({
    super.key,
    required this.values,
    required this.semanticsLabel,
    this.marketplace,
    this.width = 96,
    this.height = 32,
  });

  final List<int> values;
  final String semanticsLabel;

  /// Warna mengikuti marketplace; null = gabungan.
  final Marketplace? marketplace;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final data = lastPoints(values, maxDailyPoints);
    if (data.length < 2) return SizedBox(width: width, height: height);
    final color = marketplace?.dotColor(c) ?? c.seriesTotal;
    return Semantics(
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            width: width,
            height: height,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (data.length - 1).toDouble(),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: const FlTitlesData(show: false),
                lineTouchData: const LineTouchData(enabled: false),
                clipData: const FlClipData.none(),
                lineBarsData: [
                  LineChartBarData(
                    spots: [for (final (i, v) in data.indexed) FlSpot(i.toDouble(), v.toDouble())],
                    color: color,
                    barWidth: 2,
                    isStrokeCapRound: true,
                    isStrokeJoinRound: true,
                    // Titik akhir 8px menandai nilai terbaru.
                    dotData: FlDotData(
                      checkToShowDot: (spot, bar) => spot.x == data.length - 1,
                      getDotPainter: (spot, percent, bar, index) =>
                          FlDotCirclePainter(radius: 4, color: color, strokeWidth: 2, strokeColor: c.surface),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
