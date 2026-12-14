import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';

import '../../../app/theme.dart';

import '../../../core/marketplace.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/charts/charts.dart';
import '../../../core/widgets/state_views.dart';
import '../../chat/data/chat_models.dart';
import '../../chat/presentation/widgets/cards/chart_adapters.dart';
import '../../chat/presentation/widgets/cards/sales_summary_card.dart';
import '../../stores/data/account_repository.dart';
import '../../../core/widgets/ik_ui.dart';

/// Ringkasan omzet di luar chat. Angka dari backend (services/sales.ts), sama
/// dengan kartu omzet di chat.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Marketplace? _marketplace;

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(dashboardProvider(_marketplace));
    return Scaffold(
      appBar: AppBar(title: const Text('Ringkasan')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(dashboardProvider(_marketplace).future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final m in <Marketplace?>[null, ...Marketplace.values]) ...[
                  ChoiceChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: Text(m?.label ?? 'Semua', style: const TextStyle(fontSize: 14)),
                    selected: m == _marketplace,
                    onSelected: (_) => setState(() => _marketplace = m),
                  ),
                  const SizedBox(width: 8),
                ],
              ]),
            ),
            const SizedBox(height: 12),
            switch (summary) {
              AsyncData(:final value) when value is SalesSummaryCardData => _DashboardBody(data: value, marketplace: _marketplace),
              AsyncData() => const EmptyState(
                  icon: FLucideIcons.chartColumn,
                  title: 'Belum ada data omzet',
                  subtitle: 'Hubungkan toko atau unggah laporan penjualan dulu.',
                ),
              AsyncError(:final error) => ErrorState(
                  title: 'Ringkasan belum bisa dimuat',
                  subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
                  onRetry: () => ref.invalidate(dashboardProvider(_marketplace)),
                ),
              _ => const Padding(padding: EdgeInsets.all(24), child: Center(child: IkProgress())),
            },
          ],
        ),
      ),
    );
  }
}

/// Kartu omzet + grafik tambahan. Semua deret dari payload yang sama
/// (GET /dashboard/summary → services/sales.ts); layar ini tidak menghitung.
class _DashboardBody extends StatelessWidget {
  const _DashboardBody({required this.data, required this.marketplace});

  final SalesSummaryCardData data;
  final Marketplace? marketplace;

  @override
  Widget build(BuildContext context) {
    // "Semua": rincian per marketplace (warna per marketplace); filter: satu deret.
    final perMarketplace = marketplace == null && data.byMarketplace.length > 1;
    final monthlySeries = perMarketplace
        ? [
            for (final m in data.byMarketplace)
              IkChartSeries(label: m.marketplace.label, marketplace: m.marketplace, points: monthlyChartPoints(m.monthly)),
          ]
        : [
            IkChartSeries(
              label: marketplace?.label ?? 'Semua marketplace',
              marketplace: marketplace,
              points: monthlyChartPoints(data.monthly),
            ),
          ];
    final note = partialMonthNote(data.monthly);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SalesSummaryCard(data: data),
        if (data.monthly.isNotEmpty)
          _ChartSection(
            title: 'Omzet per bulan',
            note: note,
            child: IkSalesBarChart(series: monthlySeries),
          ),
        if (perMarketplace && data.byMarketplace.any((m) => m.daily.length >= 2))
          _ChartSection(
            title: 'Omzet harian per marketplace · ${data.periodLabel}',
            child: IkSalesLineChart(
              title: 'Omzet harian per marketplace ${data.periodLabel}',
              series: [
                for (final m in data.byMarketplace)
                  IkChartSeries(label: m.marketplace.label, marketplace: m.marketplace, points: dailyChartPoints(m.daily)),
              ],
            ),
          ),
        if (data.topProducts.isNotEmpty)
          _ChartSection(
            title: 'Produk terlaris · ${data.periodLabel}',
            child: IkTopProductsBar(
              marketplace: marketplace,
              title: 'Produk terlaris ${data.periodLabel}',
              items: [
                for (final p in data.topProducts)
                  IkBarItem(label: p.name, value: p.unitsSold, valueLabel: '${p.unitsSold} terjual'),
              ],
            ),
          ),
      ],
    );
  }
}

class _ChartSection extends StatelessWidget {
  const _ChartSection({required this.title, required this.child, this.note});

  final String title;
  final Widget child;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: IkCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
            const SizedBox(height: 12),
            child,
            if (note != null) ...[
              const SizedBox(height: 8),
              Text(note!, style: TextStyle(fontSize: 14, color: c.textSecondary)),
            ],
          ],
        ),
      ),
    );
  }
}
