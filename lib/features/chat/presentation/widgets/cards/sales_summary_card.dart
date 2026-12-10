import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/marketplace.dart';
import '../../../../../core/utils/format.dart';
import '../../../data/chat_models.dart';
import 'card_frame.dart';

class SalesSummaryCard extends StatelessWidget {
  const SalesSummaryCard({super.key, required this.data, this.onSelectTab});

  final SalesSummaryCardData data;

  /// Ganti tab marketplace (null = Semua). Fase UI: hanya tampilan.
  final ValueChanged<Marketplace?>? onSelectTab;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final up = data.changePct >= 0;
    final changeColor = up ? c.riskLow : c.riskHigh;
    final maxBar = data.monthlyBars.fold<int>(1, (m, b) => b.revenue > m ? b.revenue : m);

    return CardFrame(
      data: data,
      title: 'Omzet bulan ini · ${data.scopeLabel}',
      icon: LucideIcons.chartColumn,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final m in [...Marketplace.values, null])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(m?.label ?? 'Semua'),
                      selected: data.selected == m,
                      onSelected: onSelectTab == null ? null : (_) => onSelectTab!(m),
                      showCheckmark: false,
                      selectedColor: c.tint(c.primary),
                      side: BorderSide(color: data.selected == m ? c.primary : c.border),
                      labelStyle: TextStyle(
                        fontSize: 14,
                        fontWeight: data.selected == m ? FontWeight.w700 : FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(formatRupiah(data.revenueThisMonth), style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(up ? LucideIcons.trendingUp : LucideIcons.trendingDown, size: 16, color: changeColor),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '${formatSignedPercent(data.changePct)} dari bulan lalu (${formatRupiah(data.revenueLastMonth)})',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: changeColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StatRow(label: 'Jumlah pesanan', value: '${data.orderCount}'),
          StatRow(label: 'Rata-rata per penjualan', value: formatRupiah(data.averageOrderValue)),
          const SizedBox(height: 12),
          Semantics(
            label: 'Grafik omzet 3 bulan: ${data.monthlyBars.map((b) => '${b.label} ${formatRupiah(b.revenue)}').join(', ')}',
            excludeSemantics: true,
            child: SizedBox(
              height: 110,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < data.monthlyBars.length; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Flexible(
                              child: FractionallySizedBox(
                                heightFactor: data.monthlyBars[i].revenue / maxBar,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: i == data.monthlyBars.length - 1 ? c.primary : c.primary.withValues(alpha: 0.35),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(data.monthlyBars[i].label, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
