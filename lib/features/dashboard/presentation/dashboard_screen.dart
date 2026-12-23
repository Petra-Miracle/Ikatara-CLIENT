import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';
import 'package:go_router/go_router.dart';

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
import '../../../app/routes.dart';
import '../../chat/presentation/widgets/app_drawer.dart';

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
      drawer: const AppDrawer(current: AppRoutes.dashboard),
      appBar: AppBar(leading: const IkMenuButton(), title: const Text('Ringkasan')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(dashboardProvider(_marketplace).future),
        child: ListView(
          padding: ikPagePadding(context, top: AppSpacing.xs, bottom: AppSpacing.xxl),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final m in <Marketplace?>[null, ...Marketplace.values]) ...[
                  ChoiceChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    // Titik warna + nama (bukan logo marketplace); "Semua" ikon netral.
                    avatar: m == null
                        ? Icon(FLucideIcons.layers, size: 16, color: context.ikatera.textSecondary)
                        : _MarketplaceDot(marketplace: m),
                    showCheckmark: false,
                    label: Text(m?.label ?? 'Semua', style: const TextStyle(fontSize: 14)),
                    selected: m == _marketplace,
                    onSelected: (_) => setState(() => _marketplace = m),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ]),
            ),
            const SizedBox(height: AppSpacing.s),
            switch (summary) {
              AsyncData(:final value) when value is SalesSummaryCardData => _DashboardBody(data: value, marketplace: _marketplace),
              AsyncData() => EmptyState(
                  icon: FLucideIcons.chartColumn,
                  title: 'Belum ada data omzet',
                  subtitle: 'Unggah laporan atau hubungkan toko.',
                  action: IkButton(
                    variant: IkButtonVariant.outline,
                    icon: FLucideIcons.fileSpreadsheet,
                    onPressed: () => context.push(AppRoutes.imports),
                    child: const Text('Unggah laporan'),
                  ),
                ),
              AsyncError(:final error) => ErrorState(
                  title: 'Ringkasan belum bisa dimuat',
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
            icon: FLucideIcons.chartColumn,
            note: note,
            child: IkSalesBarChart(series: monthlySeries),
          ),
        if (perMarketplace && data.byMarketplace.any((m) => m.daily.length >= 2))
          _ChartSection(
            title: 'Omzet harian per marketplace · ${data.periodLabel}',
            icon: FLucideIcons.chartLine,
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
            icon: FLucideIcons.trophy,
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

/// Kartu grafik dengan kepala yang sama seperti `CardFrame` di chat:
/// ikon dalam kotak 28dp + judul.
class _ChartSection extends StatelessWidget {
  const _ChartSection({required this.title, required this.icon, required this.child, this.note});

  final String title;
  final IconData icon;
  final Widget child;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.m),
      child: IkCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IkIconTile(icon: icon, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    // Sejajarkan teks dengan tengah kotak ikon (28dp).
                    padding: const EdgeInsets.only(top: 4),
                    child: Semantics(
                      header: true,
                      child: Text(title, style: Theme.of(context).textTheme.titleSmall),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s),
            child,
            if (note != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(note!, style: TextStyle(fontSize: 14, color: c.textSecondary)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Titik warna marketplace untuk chip filter (pengganti logo resmi).
class _MarketplaceDot extends StatelessWidget {
  const _MarketplaceDot({required this.marketplace});

  final Marketplace marketplace;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: marketplace.dotColor(context.ikatera), shape: BoxShape.circle),
        ),
      ),
    );
  }
}
