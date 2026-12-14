import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/utils/format.dart';
import '../../../../../core/widgets/marketplace_chip.dart';
import '../../../data/chat_models.dart';
import 'card_frame.dart';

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
    final maxRevenue = data.byMarketplace.fold<int>(1, (m, r) => r.revenue > m ? r.revenue : m);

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
          if (showBreakdown) ...[
            const SizedBox(height: 12),
            Text('Per marketplace', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary)),
            const SizedBox(height: 8),
            for (final row in data.byMarketplace)
              _MarketplaceBar(row: row, fraction: row.revenue / maxRevenue),
          ],
        ],
      ),
    );
  }
}

/// Satu baris rincian: chip marketplace, omzet, persen, dan batang.
/// Panjang batang hanya skala tampilan dari angka backend.
class _MarketplaceBar extends StatelessWidget {
  const _MarketplaceBar({required this.row, required this.fraction});

  final MarketplaceRevenue row;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final pct = formatPercentChange(row.changePct);
    return Semantics(
      label: '${row.marketplace.label}: ${formatRupiah(row.revenue)}${pct == null ? '' : ', $pct'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MarketplaceChip(marketplace: row.marketplace),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    pct == null ? formatRupiah(row.revenue) : '${formatRupiah(row.revenue)} · $pct',
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FDeterminateProgress(
              value: fraction.clamp(0, 1).toDouble(),
              semanticsLabel: 'Porsi omzet ${row.marketplace.label}',
              style: .delta(
                constraints: const BoxConstraints.tightFor(height: 8),
                trackDecoration: .value(
                  BoxDecoration(color: c.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.pill)),
                ),
                fillDecoration: .value(
                  BoxDecoration(color: row.marketplace.dotColor(c), borderRadius: BorderRadius.circular(AppRadius.pill)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
