import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/utils/format.dart';
import '../../../data/chat_models.dart';
import 'card_frame.dart';

class TopProductsCard extends StatelessWidget {
  const TopProductsCard({super.key, required this.data});

  final TopProductsCardData data;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return CardFrame(
      data: data,
      title: 'Produk terlaris · ${data.scopeLabel}',
      icon: LucideIcons.trophy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.periodLabel, style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: 8),
          for (final item in data.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.surfaceMuted, shape: BoxShape.circle),
                    child: Text('${item.rank}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('${item.unitsSold} terjual · ${formatRupiah(item.revenue)}', style: TextStyle(fontSize: 14, color: c.textSecondary)),
                        if (item.lowStock != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(LucideIcons.triangleAlert, size: 14, color: c.riskMedium),
                              const SizedBox(width: 4),
                              Text('Stok tinggal ${item.lowStock}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.riskMedium)),
                            ],
                          ),
                        ],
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
