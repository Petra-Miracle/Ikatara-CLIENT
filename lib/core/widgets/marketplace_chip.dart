import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../marketplace.dart';

/// Titik warna + nama marketplace, tanpa bingkai supaya tidak ramai.
/// Sengaja TANPA logo resmi marketplace.
class MarketplaceChip extends StatelessWidget {
  const MarketplaceChip({super.key, required this.marketplace});

  final Marketplace marketplace;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: marketplace.dotColor(c), shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            marketplace.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Daftar marketplace terdampak sebuah aksi (dibungkus ke baris berikutnya).
class MarketplaceChipList extends StatelessWidget {
  const MarketplaceChipList({super.key, required this.marketplaces});

  final List<Marketplace> marketplaces;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 14,
    runSpacing: 4,
    children: [for (final m in marketplaces) MarketplaceChip(marketplace: m)],
  );
}

/// Titik marketplace + keterangan singkat dalam satu baris,
/// mis. "● Shopee · Kirim 11 Des".
class MarketplaceLine extends StatelessWidget {
  const MarketplaceLine({super.key, required this.marketplace, this.parts = const []});

  final Marketplace? marketplace;
  final List<String> parts;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final text = [?marketplace?.label, ...parts].join(' · ');
    return Row(
      children: [
        if (marketplace != null) ...[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: marketplace!.dotColor(c), shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, height: 1.35, color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}
