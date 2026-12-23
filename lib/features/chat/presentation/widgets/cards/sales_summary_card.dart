import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/utils/format.dart';
import '../../../../../core/widgets/charts/charts.dart';
import '../../../../../core/widgets/ik_layout.dart';
import '../../../data/chat_models.dart';
import 'card_frame.dart';
import 'chart_adapters.dart';

/// Kartu omzet: satu angka besar, perubahannya, lalu porsi per marketplace.
/// Semua angka & persen berasal dari backend; aplikasi hanya memformat.
class SalesSummaryCard extends StatelessWidget {
  const SalesSummaryCard({super.key, required this.data, this.showDaily = true});

  final SalesSummaryCardData data;

  /// false di layar Ringkasan (grafiknya punya kartu sendiri).
  final bool showDaily;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final pct = data.revenueChangePct;
    final pctText = formatPercentChange(pct);
    final Color changeColor = pct == null || pct == 0 ? c.textSecondary : (pct > 0 ? c.positive : c.negative);
    final IconData changeIcon = pct == null || pct == 0
        ? FLucideIcons.minus
        : (pct > 0 ? FLucideIcons.arrowUp : FLucideIcons.arrowDown);
    final allStores = data.selected == null && data.scopeLabel == 'Semua marketplace';

    return CardFrame(
      data: data,
      title: 'Omzet ${data.periodLabel}${allStores ? '' : ' · ${data.scopeLabel}'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Total omzet', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: 2),
          Text(
            formatRupiah(data.revenue),
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.6,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          // Perubahan dalam badge tipis: warna + ikon panah + tanda +/− (tidak
          // hanya warna).
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: c.tint(changeColor), borderRadius: BorderRadius.circular(AppRadius.pill)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(changeIcon, size: 16, color: changeColor),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    pctText == null ? 'Belum ada pembanding' : '$pctText vs bulan lalu',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: changeColor),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(data.basis, style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: AppSpacing.s),
          MetricStrip(
            metrics: [
              Metric('Pesanan', '${data.orderCount}'),
              Metric('Terjual', '${data.itemsSold}'),
              Metric('Rata-rata', formatRupiahCompact(data.averageOrderValue)),
            ],
          ),
          if (data.byMarketplace.length > 1) ...[
            const SizedBox(height: 18),
            IkMarketplaceShareChart(
              slices: [
                for (final row in data.byMarketplace)
                  IkShareSlice(
                    marketplace: row.marketplace,
                    value: row.revenue,
                    sharePct: row.sharePct,
                    changePct: row.changePct,
                  ),
              ],
            ),
          ],
          if (showDaily && data.daily.length >= 2)
            IkExpander(
              label: 'Grafik harian',
              child: IkSalesLineChart(
                height: 160,
                title: 'Omzet harian ${data.periodLabel}',
                series: [
                  IkChartSeries(
                    label: data.selected?.label ?? 'Semua marketplace',
                    marketplace: data.selected,
                    points: dailyChartPoints(data.daily),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
