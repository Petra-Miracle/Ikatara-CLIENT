import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../utils/format.dart';
import 'chart_data.dart';
import 'chart_frame.dart';

/// Porsi omzet per marketplace: satu batang bertumpuk + satu baris per
/// marketplace (nama, omzet, perubahan). Maks. 3 bagian. Semua angka dari backend.
class IkMarketplaceShareChart extends StatelessWidget {
  const IkMarketplaceShareChart({super.key, required this.slices});

  final List<IkShareSlice> slices;

  static String _semantics(IkShareSlice s) => [
    s.marketplace.label,
    formatRupiah(s.value),
    if (s.sharePct != null) 'porsi ${formatPercent(s.sharePct!)}',
    if (formatPercentChange(s.changePct) case final change?) '$change dari bulan lalu',
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final data = slices.take(3).toList();
    final visible = data.where((s) => s.value > 0).toList();
    if (visible.isEmpty) return Text('Belum ada omzet.', style: IkChartStyle.axis(c));
    return Semantics(
      container: true,
      label: 'Porsi omzet per marketplace. ${data.map(_semantics).join('. ')}.',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: SizedBox(
                height: 10,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, s) in visible.indexed) ...[
                      if (i > 0) const SizedBox(width: 2),
                      Expanded(flex: s.value, child: ColoredBox(color: s.marketplace.dotColor(c))),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (final s in data)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: s.marketplace.dotColor(c), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(s.marketplace.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: IkChartStyle.axis(c)),
                    ),
                    Text(formatRupiahCompact(s.value), style: IkChartStyle.label(c)),
                    if (formatPercentChange(s.changePct) case final change?) ...[
                      const SizedBox(width: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 56),
                        child: Text(
                          change,
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: chartFontSize,
                            fontWeight: FontWeight.w600,
                            color: s.changePct == 0 ? c.textSecondary : (s.changePct! > 0 ? c.positive : c.negative),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
