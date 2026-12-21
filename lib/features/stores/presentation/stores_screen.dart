import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:forui/assets.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/data_badges.dart';
import '../../../core/widgets/state_views.dart';
import '../data/account_repository.dart';
import '../../../core/widgets/ik_ui.dart';
import '../../chat/presentation/widgets/app_drawer.dart';
import 'widgets/store_name_row.dart';

/// Toko terhubung per marketplace + mode koneksinya (AGENTS.md §2.4).
class StoresScreen extends ConsumerWidget {
  const StoresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stores = ref.watch(storesProvider);
    return Scaffold(
      drawer: const AppDrawer(current: AppRoutes.stores),
      appBar: AppBar(leading: const IkMenuButton(), title: const Text('Toko terhubung')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(storesProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.m, AppSpacing.xs, AppSpacing.m, AppSpacing.xxl),
          children: [
            switch (stores) {
              AsyncData(:final value) when value == null || value.stores.isEmpty => const EmptyState(
                  icon: FLucideIcons.store,
                  title: 'Belum ada toko',
                  subtitle: 'Tokomu muncul di sini.',
                ),
              AsyncData(:final value?) => Column(
                  children: [
                    for (final s in value.stores) ...[_StoreTile(store: s), const SizedBox(height: AppSpacing.s)],
                  ],
                ),
              AsyncError(:final error) => ErrorState(
                  title: 'Daftar toko belum bisa dimuat',
                  subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
                  onRetry: () => ref.invalidate(storesProvider),
                ),
              // Jarak vertikal sama dengan EmptyState/ErrorState supaya layar tidak melompat.
              _ => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: IkProgress()),
                ),
            },
            const SizedBox(height: AppSpacing.xs),
            // Keterangan + jalan ke data asli dalam satu kartu, tidak menggantung.
            IkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const IkIconTile(icon: FLucideIcons.fileSpreadsheet),
                      const SizedBox(width: AppSpacing.s),
                      Expanded(
                        child: Text(
                          'Toko simulasi untuk demo.',
                          style: TextStyle(fontSize: 14, color: context.ikatera.textSecondary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s),
                  IkButton(
                    variant: IkButtonVariant.outline,
                    onPressed: () => context.push(AppRoutes.imports),
                    icon: FLucideIcons.upload,
                    child: const Text('Unggah laporan'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreTile extends StatelessWidget {
  const _StoreTile({required this.store});

  final ConnectedStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final (modeText, canAct) = switch (store.mode) {
      StoreMode.simulated => ('Aksi lewat persetujuanmu.', true),
      StoreMode.imported => ('Hanya data laporan.', false),
      StoreMode.live => ('Belum aktif.', false),
    };
    return IkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StoreNameRow(store: store),
          const SizedBox(height: AppSpacing.s),
          Wrap(spacing: AppSpacing.xs, runSpacing: 6, children: [
            if (store.mode == StoreMode.imported && store.lastImportedAt != null)
              ImportedDataBadge(uploadedAt: store.lastImportedAt!)
            else if (store.mode == StoreMode.simulated)
              const SimulationBadge(),
          ]),
          const SizedBox(height: AppSpacing.xs),
          _IconLine(
            icon: FLucideIcons.package,
            color: c.textSecondary,
            text: '${store.productCount} produk · ${store.orderCount} pesanan',
          ),
          const SizedBox(height: AppSpacing.xxs),
          _IconLine(
            icon: canAct ? FLucideIcons.circleCheckBig : FLucideIcons.info,
            color: canAct ? c.riskLow : c.textSecondary,
            text: modeText,
          ),
        ],
      ),
    );
  }
}

/// Baris ikon kecil + teks abu-abu.
class _IconLine extends StatelessWidget {
  const _IconLine({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: TextStyle(fontSize: 14, color: context.ikatera.textSecondary))),
        ],
      );
}
