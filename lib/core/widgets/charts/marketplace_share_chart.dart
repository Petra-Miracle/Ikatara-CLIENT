import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../utils/format.dart';
import 'chart_data.dart';
import 'chart_frame.dart';

/// Porsi omzet per marketplace (donat + daftar). Maks. 3 bagian (Shopee,
/// Tokopedia, TikTok Shop). Persen hanya tampil bila dikirim backend.
class IkMarketplaceShareChart extends StatelessWidget {
  const IkMarketplaceShareChart({
    super.key,
    required this.slices,
    this.size = 96,
    this.loading = false,
    this.error,
    this.onRetry,
  });

  final List<IkShareSlice> slices;
  final double size;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final data = slices.take(3).toList();
    final isEmpty = data.every((s) => s.value <= 0);
    // Tinggi cukup untuk donat dan daftar (2–3 baris teks per marketplace).
    // Ikut ukuran huruf HP: teks diperbesar → baris lebih tinggi, tidak terpotong.
    final lines = data.any((s) => s.detail != null) ? 3 : 2;
    final rowHeight = math.max(lines == 3 ? 68.0 : 48.0, 4 + lines * _lineHeight(context, IkChartStyle.label(c)));
    final height = math.max(size, data.length * rowHeight);
    return IkChartFrame(
      height: height,
      loading: loading,
      error: error,
      onRetry: onRetry,
      isEmpty: isEmpty,
      emptyMessage: 'Belum ada omzet.',
      semanticsLabel: 'Porsi omzet per marketplace. ${[
        for (final s in data)
          '${s.marketplace.label} ${formatRupiah(s.value)}${s.sharePct == null ? '' : ', ${formatPercent(s.sharePct!)}'}${s.detail == null ? '' : ', ${s.detail}'}',
      ].join('. ')}.',
      builder: (context) => Row(
        children: [
          SizedBox.square(
            dimension: size,
            child: PieChart(
              PieChartData(
                startDegreeOffset: -90,
                sectionsSpace: 2,
                centerSpaceRadius: size / 2 - 18,
                pieTouchData: PieTouchData(enabled: false),
                sections: [
                  for (final s in data)
                    if (s.value > 0)
                      PieChartSectionData(
                        value: s.value.toDouble(),
                        color: s.marketplace.dotColor(c),
                        radius: 16,
                        showTitle: false,
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final s in data)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(color: s.marketplace.dotColor(c), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Baris 1: nama + porsi; baris 2: Rupiah (muat di kartu ±300dp).
                              Text(
                                '${s.marketplace.label}${s.sharePct == null ? '' : ' · ${formatPercent(s.sharePct!)}'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IkChartStyle.axis(c),
                              ),
                              Text(
                                formatRupiah(s.value),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IkChartStyle.label(c),
                              ),
                              if (s.detail != null)
                                Text(s.detail!, maxLines: 1, overflow: TextOverflow.ellipsis, style: IkChartStyle.axis(c)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Tinggi satu baris teks [style] dengan font dan skala teks yang sedang dipakai.
  static double _lineHeight(BuildContext context, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: 'Ag', style: DefaultTextStyle.of(context).style.merge(style)),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }
}
