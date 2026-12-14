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
    this.size = 120,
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
    // Tinggi cukup untuk donat dan daftar (2 baris teks per marketplace).
    final height = size > data.length * 48.0 ? size : data.length * 48.0;
    return IkChartFrame(
      height: height,
      loading: loading,
      error: error,
      onRetry: onRetry,
      isEmpty: isEmpty,
      emptyMessage: 'Belum ada omzet di marketplace mana pun.',
      semanticsLabel: 'Porsi omzet per marketplace. ${[
        for (final s in data)
          '${s.marketplace.label} ${formatRupiah(s.value)}${s.sharePct == null ? '' : ', ${formatPercent(s.sharePct!)}'}',
      ].join('. ')}.',
      builder: (context) => Row(
        children: [
          SizedBox.square(
            dimension: size,
            child: PieChart(
              PieChartData(
                startDegreeOffset: -90,
                sectionsSpace: 2,
                centerSpaceRadius: size / 2 - 22,
                pieTouchData: PieTouchData(enabled: false),
                sections: [
                  for (final s in data)
                    if (s.value > 0)
                      PieChartSectionData(
                        value: s.value.toDouble(),
                        color: s.marketplace.dotColor(c),
                        radius: 20,
                        showTitle: false,
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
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
                              Text(
                                s.marketplace.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IkChartStyle.axis(c),
                              ),
                              Text(
                                '${formatRupiah(s.value)}${s.sharePct == null ? '' : ' · ${formatPercent(s.sharePct!)}'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: IkChartStyle.label(c),
                              ),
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
}
