import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/utils/format.dart';
import '../../../../../core/widgets/charts/charts.dart';
import '../../../data/chat_models.dart';
import 'card_frame.dart';
import 'chart_adapters.dart';

/// Kartu omzet: bulan ini vs periode yang sama bulan lalu.
/// Semua angka & persen berasal dari backend; aplikasi hanya memformat.
class SalesSummaryCard extends StatelessWidget {
  const SalesSummaryCard({super.key, required this.data});

  final SalesSummaryCardData data;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final pct = data.revenueChangePct;
    final pctText = formatPercentChange(pct);
    final Color changeColor = pct == null || pct == 0 ? c.textSecondary : (pct > 0 ? c.riskLow : c.riskHigh);
    final IconData changeIcon = pct == null || pct == 0
        ? FLucideIcons.minus
        : (pct > 0 ? FLucideIcons.trendingUp : FLucideIcons.trendingDown);
    final showBreakdown = data.byMarketplace.length > 1;

    return CardFrame(
      data: data,
      title: 'Omzet ${data.periodLabel} · ${data.scopeLabel}',
      icon: FLucideIcons.chartColumn,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(formatRupiah(data.revenue), style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: const EdgeInsets.only(top: 2), child: Icon(changeIcon, size: 16, color: changeColor)),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  pctText == null
                      ? 'Belum ada pembanding (bulan lalu ${formatRupiah(data.previousRevenue)})'
                      : '$pctText dari bulan lalu (${formatRupiah(data.previousRevenue)})',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: changeColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(data.basis, style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: 8),
          StatRow(label: 'Jumlah pesanan', value: '${data.orderCount}'),
          StatRow(label: 'Rata-rata per penjualan', value: formatRupiah(data.averageOrderValue)),
          StatRow(label: 'Barang terjual', value: '${data.itemsSold}'),
          if (data.daily.length >= 2) ...[
            const SizedBox(height: 16),
            Text('Omzet harian', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary)),
            const SizedBox(height: 8),
            IkSalesLineChart(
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
          ],
          if (showBreakdown) ...[
            const SizedBox(height: 16),
            Text('Per marketplace', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary)),
            const SizedBox(height: 8),
            IkMarketplaceShareChart(
              slices: [
                for (final row in data.byMarketplace)
                  IkShareSlice(
                    marketplace: row.marketplace,
                    value: row.revenue,
                    sharePct: row.sharePct,
                    detail: marketplaceChangeDetail(row),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
