import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../marketplace.dart';
import '../../utils/format.dart';
import 'chart_data.dart';
import 'chart_frame.dart';

/// Produk terlaris (peringkat 1 di atas): nama + nilai di satu baris, batang
/// tipis di bawahnya. Tinggi mengikuti teks, jadi aman untuk huruf besar.
/// Urutan & nilai dari backend.
class IkTopProductsBar extends StatelessWidget {
  const IkTopProductsBar({
    super.key,
    required this.items,
    this.marketplace,
    this.maxItems = 5,
    this.title = 'Produk terlaris',
  });

  final List<IkBarItem> items;

  /// Warna batang mengikuti marketplace; null = gabungan.
  final Marketplace? marketplace;
  final int maxItems;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final data = items.take(maxItems).toList();
    final color = marketplace?.dotColor(c) ?? c.primary;
    final maxValue = data.fold(0, (m, i) => i.value > m ? i.value : m);
    if (maxValue <= 0) return Text('Belum ada yang terjual.', style: IkChartStyle.axis(c));
    String valueText(IkBarItem i) => i.valueLabel ?? formatRupiah(i.value);
    return Semantics(
      container: true,
      label: '$title. ${[for (final (n, i) in data.indexed) 'Peringkat ${n + 1} ${i.label}, ${valueText(i)}'].join('. ')}.',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (n, i) in data.indexed) ...[
              if (n > 0) const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      i.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: IkChartStyle.label(c, weight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(valueText(i), style: IkChartStyle.label(c, weight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: Container(
                  height: 6,
                  color: c.surfaceMuted,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: i.value / maxValue,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppRadius.pill)),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
