import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/widgets/marketplace_chip.dart';
import '../../../data/chat_models.dart';

/// Notifikasi ringkas pesanan baru.
class OrderAlertCard extends StatelessWidget {
  const OrderAlertCard({super.key, required this.data});

  final OrderAlertCardData data;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: c.tint(c.primary), borderRadius: BorderRadius.circular(AppRadius.m)),
        child: Row(
          children: [
            Icon(LucideIcons.shoppingBag, size: 20, color: c.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(data.summary, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary))),
            const SizedBox(width: 8),
            MarketplaceChip(marketplace: data.marketplace),
          ],
        ),
      ),
    );
  }
}

/// Pertanyaan stok untuk pesanan baru: "Ada / Habis / Ada sebagian"
/// (AGENTS.md §4 Alur 2). Stok tidak diubah sebelum penjual menjawab.
class StockQuestionCard extends StatelessWidget {
  const StockQuestionCard({super.key, required this.data, required this.onAnswer});

  final StockQuestionCardData data;
  final ValueChanged<StockAnswer> onAnswer;

  static String labelFor(StockAnswer a) => switch (a) {
        StockAnswer.available => 'Ada',
        StockAnswer.outOfStock => 'Habis',
        StockAnswer.partial => 'Ada sebagian',
      };

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final answered = data.answer != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pesanan ${data.quantity} ${data.productName} dari ${data.marketplace.label}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text('Pembeli: ${data.buyerLabel} · Stok tercatat ${data.recordedStock}', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: 12),
          if (answered)
            Row(
              children: [
                Icon(LucideIcons.check, size: 18, color: c.riskLow),
                const SizedBox(width: 6),
                Text('Kamu menjawab: ${labelFor(data.answer!)}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary)),
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in StockAnswer.values)
                  a == StockAnswer.available
                      ? FilledButton(onPressed: () => onAnswer(a), child: Text(labelFor(a)))
                      : OutlinedButton(onPressed: () => onAnswer(a), child: Text(labelFor(a))),
              ],
            ),
        ],
      ),
    );
  }
}
