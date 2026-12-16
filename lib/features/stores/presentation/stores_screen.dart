import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:forui/assets.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/data_badges.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../data/account_repository.dart';
import '../../../core/widgets/ik_ui.dart';

/// Toko terhubung per marketplace + mode koneksinya (AGENTS.md §2.4).
class StoresScreen extends ConsumerWidget {
  const StoresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stores = ref.watch(storesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Toko terhubung')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(storesProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            switch (stores) {
              AsyncData(:final value) when value == null || value.stores.isEmpty => const EmptyState(
                  icon: FLucideIcons.store,
                  title: 'Belum ada toko',
                ),
              AsyncData(:final value?) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IkGroup(children: [for (final s in value.stores) _StoreTile(store: s)]),
                    // Cukup sekali per layar, bukan di tiap baris.
                    if (value.stores.any((s) => s.mode == StoreMode.simulated))
                      const Padding(padding: EdgeInsets.only(top: 12, left: 4), child: SimulationBadge()),
                  ],
                ),
              AsyncError(:final error) => ErrorState(
                  title: 'Gagal memuat',
                  subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
                  onRetry: () => ref.invalidate(storesProvider),
                ),
              _ => const Padding(padding: EdgeInsets.all(24), child: Center(child: IkProgress())),
            },
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: IkButton(variant: IkButtonVariant.outline,
                onPressed: () => context.push(AppRoutes.imports),
                icon: FLucideIcons.fileSpreadsheet,
                child: const Text('Unggah laporan'),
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
    return IkRow(
      leading: IkIconDot(icon: FLucideIcons.store, color: store.marketplace.dotColor(context.ikatera)),
      title: store.name,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(store.marketplace.label),
          Text('${store.productCount} produk · ${store.orderCount} pesanan'),
          if (store.mode == StoreMode.imported && store.lastImportedAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: ImportedDataBadge(uploadedAt: store.lastImportedAt!),
            ),
        ],
      ),
    );
  }
}
