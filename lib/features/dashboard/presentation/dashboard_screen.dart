import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';

import '../../../core/marketplace.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/charts/charts.dart';
import '../../../core/widgets/ik_layout.dart';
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
          padding: ikPagePadding(context),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final m in <Marketplace?>[null, ...Marketplace.values]) ...[
                  ChoiceChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: Text(m?.label ?? 'Semua', style: const TextStyle(fontSize: 14)),
                    showCheckmark: false,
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
              AsyncData() => EmptyState(
                  icon: FLucideIcons.chartColumn,
                  title: 'Belum ada omzet',
                  action: IkButton(
                    variant: IkButtonVariant.outline,
                    icon: FLucideIcons.fileSpreadsheet,
                    onPressed: () => context.push(AppRoutes.imports),
                    child: const Text('Unggah laporan'),
                  ),
                ),
              AsyncError(:final error) => ErrorState(
                  title: 'Gagal memuat',
                  subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
                  onRetry: () => ref.invalidate(dashboardProvider(_marketplace)),
                ),
              _ => const IkListSkeleton(),
            },
          ],
        ),
      ),
    );
  }
}

/// Kartu omzet, satu grafik (harian/bulanan), lalu produk terlaris. Semua deret
/// dari payload yang sama (GET /dashboard/summary → services/sales.ts); layar
/// ini tidak menghitung. Rincian per marketplace lewat chip di atas.
class _DashboardBody extends StatefulWidget {
  const _DashboardBody({required this.data, required this.marketplace});

  final SalesSummaryCardData data;
  final Marketplace? marketplace;

  @override
  State<_DashboardBody> createState() => _DashboardBodyState();
}

class _DashboardBodyState extends State<_DashboardBody> {
  bool _monthly = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final marketplace = widget.marketplace;
    final label = marketplace?.label ?? 'Semua marketplace';
    final hasDaily = data.daily.length >= 2;
    final hasMonthly = data.monthly.isNotEmpty;
    final monthly = hasMonthly && (_monthly || !hasDaily);
    final note = monthly ? partialMonthNote(data.monthly) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SalesSummaryCard(data: data, showDaily: false),
        if (hasDaily || hasMonthly) ...[
          const SizedBox(height: 12),
          IkCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasDaily && hasMonthly) ...[
                  IkSegmented<bool>(
                    options: const [(false, 'Harian'), (true, 'Bulanan')],
                    selected: monthly,
                    onSelect: (v) => setState(() => _monthly = v),
                  ),
                  const SizedBox(height: 16),
                ],
                if (monthly)
                  IkSalesBarChart(
                    series: [IkChartSeries(label: label, marketplace: marketplace, points: monthlyChartPoints(data.monthly))],
                  )
                else
                  IkSalesLineChart(
                    title: 'Omzet harian ${data.periodLabel}',
                    series: [IkChartSeries(label: label, marketplace: marketplace, points: dailyChartPoints(data.daily))],
                  ),
                if (note != null) ...[
                  const SizedBox(height: 8),
                  Text(note, style: TextStyle(fontSize: 14, color: context.ikatera.textSecondary)),
                ],
              ],
            ),
          ),
        ],
        if (data.topProducts.isNotEmpty) ...[
          const SizedBox(height: 12),
          IkCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Produk terlaris',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.ikatera.textSecondary),
                  ),
                ),
                const SizedBox(height: 14),
                IkTopProductsBar(
                  marketplace: marketplace,
                  title: 'Produk terlaris ${data.periodLabel}',
                  items: [
                    for (final p in data.topProducts)
                      IkBarItem(label: p.name, value: p.unitsSold, valueLabel: '${p.unitsSold} terjual'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
