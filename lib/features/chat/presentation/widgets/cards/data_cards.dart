import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/utils/format.dart';
import '../../../../../core/widgets/marketplace_chip.dart';
import '../../../data/chat_models.dart';
import 'card_frame.dart';
import '../../../../../core/widgets/ik_ui.dart';

/// Daftar pesanan (`order_list`).
class OrderListCard extends StatelessWidget {
  const OrderListCard({super.key, required this.data});

  final OrderListCardData data;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final secondary = TextStyle(fontSize: 14, color: c.textSecondary);
    return CardFrame(
      data: data,
      title: '${data.statusLabel} (${data.orders.length})',
      icon: FLucideIcons.shoppingBag,
      child: data.orders.isEmpty
          ? Text('Tidak ada pesanan.', style: secondary)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < data.orders.length; i++) ...[
                  if (i > 0) Divider(height: 20, color: c.border),
                  _OrderRowView(row: data.orders[i]),
                ],
              ],
            ),
    );
  }
}

class _OrderRowView extends StatelessWidget {
  const _OrderRowView({required this.row});

  final OrderRow row;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final secondary = TextStyle(fontSize: 14, color: c.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(row.itemsLabel, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
            const SizedBox(width: 8),
            Text(formatRupiah(row.totalAmount), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          [row.number, row.storeName, if (row.buyerCity != null) row.buyerCity!].join(' · '),
          style: secondary,
        ),
        if (row.shipBy != null) ...[
          const SizedBox(height: 2),
          Text('Kirim paling lambat ${formatDayMonthTime(row.shipBy!)}', style: secondary),
        ],
        if (row.marketplace != null) ...[
          const SizedBox(height: 6),
          MarketplaceChip(marketplace: row.marketplace!),
        ],
      ],
    );
  }
}

/// Stok tercatat (`stock_list`).
class StockListCard extends StatelessWidget {
  const StockListCard({super.key, required this.data});

  final StockListCardData data;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final secondary = TextStyle(fontSize: 14, color: c.textSecondary);
    return CardFrame(
      data: data,
      title: 'Stok tercatat',
      icon: FLucideIcons.package,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Stok fisik bisa berbeda. Cek barangnya sebelum mengubah stok.', style: secondary),
          const SizedBox(height: 8),
          if (data.listings.isEmpty) Text('Produk tidak ditemukan.', style: secondary),
          for (final row in data.listings)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('${row.storeName} · ${formatRupiah(row.price)}', style: secondary),
                        if (row.marketplace != null) ...[
                          const SizedBox(height: 4),
                          MarketplaceChip(marketplace: row.marketplace!),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${row.stock}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: row.stock == 0 ? c.riskHigh : c.textPrimary,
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

/// Toko terhubung (`store_list`).
class StoreListCard extends StatelessWidget {
  const StoreListCard({super.key, required this.data});

  final StoreListCardData data;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final secondary = TextStyle(fontSize: 14, color: c.textSecondary);
    return CardFrame(
      data: data,
      title: 'Toko terhubung (${data.stores.length})',
      icon: FLucideIcons.store,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final s in data.stores)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    [
                      s.modeLabel,
                      '${s.productCount} produk',
                      if (s.lastImportedAt != null) 'diunggah ${formatShortDate(s.lastImportedAt!)}',
                    ].join(' · '),
                    style: secondary,
                  ),
                  if (s.marketplace != null) ...[
                    const SizedBox(height: 4),
                    MarketplaceChip(marketplace: s.marketplace!),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Pilihan tombol (`choice`): ketuk = kirim perintah sebagai pesan.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({super.key, required this.data, this.onChoose});

  final ChoiceCardData data;
  final ValueChanged<String>? onChoose;

  @override
  Widget build(BuildContext context) {
    return CardFrame(
      data: data,
      title: data.question,
      icon: FLucideIcons.listChecks,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final o in data.options)
            IkButton(variant: IkButtonVariant.outline,
              onPressed: onChoose == null ? null : () => onChoose!(o.command),
              child: Text(o.label),
            ),
        ],
      ),
    );
  }
}

/// Toko mode impor: checklist manual, tanpa tombol eksekusi.
class ManualActionCard extends StatelessWidget {
  const ManualActionCard({super.key, required this.data});

  final ManualActionCardData data;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return CardFrame(
      data: data,
      title: 'Lakukan manual di Seller Centre',
      icon: FLucideIcons.clipboardList,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.summary, style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: 10),
          for (var i = 0; i < data.checklist.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    child: Text('${i + 1}.', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textSecondary)),
                  ),
                  Expanded(child: Text(data.checklist[i], style: const TextStyle(fontSize: 14))),
                ],
              ),
            ),
          if (data.marketplaces.isNotEmpty) ...[
            const SizedBox(height: 6),
            MarketplaceChipList(marketplaces: data.marketplaces),
          ],
        ],
      ),
    );
  }
}

/// Hasil setelah persetujuan diputuskan (`action_result`).
class ActionResultCard extends StatelessWidget {
  const ActionResultCard({super.key, required this.data});

  final ActionResultCardData data;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final (IconData icon, Color fg) = data.rejected
        ? (FLucideIcons.x, c.textSecondary)
        : data.ok
            ? (FLucideIcons.circleCheck, c.riskLow)
            : (FLucideIcons.circleAlert, c.riskHigh);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadius.m),
          border: Border.all(color: data.rejected ? c.border : fg, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(width: 10),
            Expanded(child: Text(data.summary, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary))),
          ],
        ),
      ),
    );
  }
}
