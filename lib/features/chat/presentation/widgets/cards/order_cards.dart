import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/widgets/marketplace_chip.dart';
import '../../../data/chat_models.dart';
import '../../../../../core/widgets/ik_ui.dart';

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
            Icon(FLucideIcons.shoppingBag, size: 20, color: c.primary),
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
/// "Ada sebagian": tanya berapa barang yang benar-benar ada. null = batal.
Future<int?> showAvailableCountDialog(BuildContext context, StockQuestionCardData data) =>
    showIkDialogWith<int>(context: context, builder: (_, animation) => _AvailableCountDialog(data: data, animation: animation));

class _AvailableCountDialog extends StatefulWidget {
  const _AvailableCountDialog({required this.data, this.animation});

  final StockQuestionCardData data;
  final Animation<double>? animation;

  @override
  State<_AvailableCountDialog> createState() => _AvailableCountDialogState();
}

class _AvailableCountDialogState extends State<_AvailableCountDialog> {
  late int _count = (widget.data.quantity - 1).clamp(0, 999);

  void _set(int value) => setState(() => _count = value.clamp(0, 999));

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final d = widget.data;
    final enough = _count >= d.quantity;
    return IkDialog(
      animation: widget.animation,
      title: 'Ada berapa yang siap?',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Dipesan ${d.quantity} · ${d.productName}', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.outlined(
                tooltip: 'Kurangi',
                onPressed: _count > 0 ? () => _set(_count - 1) : null,
                icon: const Icon(FLucideIcons.minus),
              ),
              SizedBox(
                width: 72,
                child: Semantics(
                  liveRegion: true,
                  label: '$_count barang',
                  child: ExcludeSemantics(
                    child: Text('$_count', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                  ),
                ),
              ),
              IconButton.outlined(tooltip: 'Tambah', onPressed: () => _set(_count + 1), icon: const Icon(FLucideIcons.plus)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            enough
                ? 'Cukup · sisa stok ${_count - d.quantity}'
                : 'Kurang · agen akan usulkan tolak',
            style: TextStyle(fontSize: 14, color: c.textPrimary),
          ),
        ],
      ),
      actions: [
        IkButton(variant: IkButtonVariant.ghost, onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
        IkButton(onPressed: () => Navigator.of(context).pop(_count), child: const Text('Kirim')),
      ],
    );
  }
}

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
    return IkCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${data.quantity}× ${data.productName}',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.3, color: c.textPrimary),
          ),
          const SizedBox(height: 4),
          MarketplaceLine(marketplace: data.marketplace, parts: [if (data.recordedStock != null) 'Stok tercatat ${data.recordedStock}']),
          const SizedBox(height: 14),
          if (answered)
            Row(
              children: [
                Icon(FLucideIcons.check, size: 18, color: c.riskLow),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Jawabanmu: ${labelFor(data.answer!)}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary)),
                ),
              ],
            )
          else ...[
            Text('Barangnya ada?', style: TextStyle(fontSize: 14, color: c.textSecondary)),
            const SizedBox(height: 8),
            // Dua jawaban paling umum selebar kartu; "Ada sebagian" di bawahnya.
            Row(
              children: [
                Expanded(
                  child: IkButton(onPressed: () => onAnswer(StockAnswer.available), child: Text(labelFor(StockAnswer.available))),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: IkButton(
                    variant: IkButtonVariant.outline,
                    onPressed: () => onAnswer(StockAnswer.outOfStock),
                    child: Text(labelFor(StockAnswer.outOfStock)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            IkButton(
              variant: IkButtonVariant.ghost,
              onPressed: () => onAnswer(StockAnswer.partial),
              child: Text(labelFor(StockAnswer.partial)),
            ),
          ],
        ],
      ),
    );
  }
}
