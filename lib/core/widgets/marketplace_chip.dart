import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../app/theme.dart';
import '../marketplace.dart';

/// Label teks netral + titik warna. Sengaja TANPA logo resmi marketplace.
class MarketplaceChip extends StatelessWidget {
  const MarketplaceChip({super.key, required this.marketplace});

  final Marketplace marketplace;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    // FBadge Forui bergaya outline: titik warna + label teks.
    return FBadge(
      style: .delta(
        decoration: .value(
          BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        labelTextStyle: .value(TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary)),
        padding: .value(const EdgeInsets.symmetric(horizontal: 10, vertical: 5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: marketplace.dotColor(c), shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(marketplace.label),
        ],
      ),
    );
  }
}

/// Daftar marketplace terdampak sebuah aksi (dibungkus ke baris berikutnya).
class MarketplaceChipList extends StatelessWidget {
  const MarketplaceChipList({super.key, required this.marketplaces});

  final List<Marketplace> marketplaces;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [for (final m in marketplaces) MarketplaceChip(marketplace: m)],
    );
  }
}
