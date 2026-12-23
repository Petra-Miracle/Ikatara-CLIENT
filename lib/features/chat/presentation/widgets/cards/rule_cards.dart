import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/utils/format.dart';
import '../../../../../core/widgets/data_badges.dart';
import '../../../data/chat_models.dart';
import 'card_frame.dart';
import '../../../../../core/widgets/ik_ui.dart';

/// Aksi yang berjalan otomatis karena aturan toko; selalu dilaporkan
/// dan bisa dibatalkan selama masih memungkinkan (AGENTS.md §4 Alur 7).
class AutoActionCard extends StatelessWidget {
  const AutoActionCard({super.key, required this.data, this.onUndo});

  final AutoActionCardData data;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return CardFrame(
      data: data,
      trailingBadges: const [AutoByRuleBadge()],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(data.ruleLabel, style: TextStyle(fontSize: 14, color: c.textSecondary)),
          if (data.undoable) ...[
            const SizedBox(height: 12),
            IkButton(variant: IkButtonVariant.outline, onPressed: onUndo, child: const Text('Batalkan')),
          ],
        ],
      ),
    );
  }
}

/// Permintaan yang tidak dijalankan karena melanggar aturan toko.
class RuleBlockedCard extends StatelessWidget {
  const RuleBlockedCard({super.key, required this.data, this.onEditRule});

  final RuleBlockedCardData data;
  final VoidCallback? onEditRule;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return CardFrame(
      data: data,
      borderColor: c.riskHigh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(FLucideIcons.ban, size: 18, color: c.riskHigh),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Tidak saya jalankan',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.riskHigh),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(data.ruleText, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 12),
          IkButton(variant: IkButtonVariant.outline, onPressed: onEditRule, child: const Text('Ubah aturan')),
        ],
      ),
    );
  }
}

/// Ringkasan draf produk baru (Alur 3); deskripsi buatan AI wajib berlabel.
class ListingDraftCard extends StatelessWidget {
  const ListingDraftCard({super.key, required this.data, this.onEdit});

  final ListingDraftCardData data;
  final ValueChanged<ListingDraftCardData>? onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final range = (data.priceMin, data.priceMax);
    return CardFrame(
      data: data,
      title: data.published ? 'Sudah dipasang' : 'Draf baru',
      trailingBadges: [if (data.aiGenerated) const AiContentBadge()],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.3, color: c.textPrimary)),
          const SizedBox(height: 4),
          Text(
            [
              data.category,
              if (range case (final min?, final max?)) '${formatRupiah(min)}–${formatRupiah(max)}',
            ].join(' · '),
            style: TextStyle(fontSize: 14, color: c.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(data.description, style: const TextStyle(fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: IkButton(
              variant: data.published ? IkButtonVariant.outline : IkButtonVariant.primary,
              onPressed: onEdit == null || data.draftId == null ? null : () => onEdit!(data),
              child: Text(data.published ? 'Lihat draf' : 'Cek & pasang'),
            ),
          ),
        ],
      ),
    );
  }
}
