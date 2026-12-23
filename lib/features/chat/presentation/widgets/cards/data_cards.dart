import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/utils/format.dart';
import '../../../../../core/widgets/ik_layout.dart';
import '../../../../../core/widgets/marketplace_chip.dart';
import '../../../data/chat_models.dart';
import 'card_frame.dart';
import '../../../../../core/widgets/ik_ui.dart';

/// Baris di dalam kartu data (kartu sudah punya padding sendiri).
const _rowPadding = EdgeInsets.symmetric(vertical: 8);

/// Daftar pesanan (`order_list`).
class OrderListCard extends StatelessWidget {
  const OrderListCard({super.key, required this.data, this.onProcess});

  final OrderListCardData data;
  final ValueChanged<StockQuestionCardData>? onProcess;

  StockQuestionCardData? _question(OrderRow o) => onProcess == null ? null : o.question;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return CardFrame(
      data: data,
      title: '${data.statusLabel} (${data.orders.length})',
      child: data.orders.isEmpty
          ? Text('Tidak ada pesanan.', style: TextStyle(fontSize: 14, color: c.textSecondary))
          : IkLimitedList(
              children: [
                for (final o in data.orders)
                  IkRow(
                    padding: _rowPadding,
                    title: o.itemsLabel,
                    subtitle: MarketplaceLine(
                      marketplace: o.marketplace,
                      parts: [
                        // Pesanan baru: nilai pindah ke sini, kanan dipakai tombol.
                        if (_question(o) != null)
                          formatRupiah(o.totalAmount)
                        else if (o.shipBy != null)
                          'Kirim ${formatDayMonth(o.shipBy!)}'
                        else
                          o.number,
                      ],
                    ),
                    trailing: switch (_question(o)) {
                      final q? => IkButton(
                          variant: IkButtonVariant.outline,
                          onPressed: () => onProcess!(q),
                          semanticsLabel: 'Proses ${o.itemsLabel}',
                          child: const Text('Proses'),
                        ),
                      null => _Value(formatRupiah(o.totalAmount)),
                    },
                  ),
              ],
            ),
    );
  }
}

/// Stok tercatat (`stock_list`).
class StockListCard extends StatelessWidget {
  const StockListCard({super.key, required this.data});

  final StockListCardData data;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final secondary = TextStyle(fontSize: 14, color: c.textSecondary);
    return CardFrame(
      data: data,
      title: 'Stok tercatat',
      child: data.listings.isEmpty
          ? Text('Produk tidak ditemukan.', style: secondary)
          : IkLimitedList(
              limit: 5,
              children: [
                for (final l in data.listings)
                  IkRow(
                    padding: _rowPadding,
                    title: l.title,
                    subtitle: MarketplaceLine(marketplace: l.marketplace, parts: [formatRupiah(l.price)]),
                    trailing: _Value(l.stock == 0 ? 'Habis' : '${l.stock}', color: l.stock == 0 ? c.riskHigh : null),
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
  Widget build(BuildContext context) => CardFrame(
    data: data,
    title: 'Toko terhubung (${data.stores.length})',
    child: IkLimitedList(
      limit: 5,
      children: [
        for (final s in data.stores)
          IkRow(
            padding: _rowPadding,
            title: s.name,
            subtitle: MarketplaceLine(
              marketplace: s.marketplace,
              parts: [
                '${s.productCount} produk',
                if (s.lastImportedAt != null) 'diunggah ${formatShortDate(s.lastImportedAt!)}',
              ],
            ),
          ),
      ],
    ),
  );
}

/// Nilai utama di ujung kanan baris.
class _Value extends StatelessWidget {
  const _Value(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      Text(
        text,
        textAlign: TextAlign.end,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: color ?? context.ikatara.textPrimary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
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
    final c = context.ikatara;
    return CardFrame(
      data: data,
      title: 'Lakukan sendiri di Seller Centre',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.summary, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textPrimary)),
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
    final c = context.ikatara;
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
