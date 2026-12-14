import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/widgets/charts/charts.dart';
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
      icon: FLucideIcons.trophy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.periodLabel, style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: 8),
          IkTopProductsBar(
            title: 'Produk terlaris ${data.periodLabel}',
            items: [
              for (final item in data.items)
                IkBarItem(label: item.name, value: item.unitsSold, valueLabel: '${item.unitsSold} terjual'),
            ],
          ),
          // Penanda stok menipis tetap sebagai teks + ikon (bukan warna saja).
          for (final item in data.items.where((i) => i.lowStock != null))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Icon(FLucideIcons.triangleAlert, size: 16, color: c.riskMedium),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${item.name}: stok tinggal ${item.lowStock}',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.riskMedium),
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
