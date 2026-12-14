import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:forui/assets.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/data_badges.dart';
import '../../../core/widgets/marketplace_chip.dart';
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
                  subtitle: 'Toko Shopee, Tokopedia, dan TikTok Shop milikmu akan tampil di sini.',
                ),
              AsyncData(:final value?) => Column(
                  children: [for (final s in value.stores) ...[_StoreTile(store: s), const SizedBox(height: 8)]],
                ),
              AsyncError(:final error) => ErrorState(
                  title: 'Daftar toko belum bisa dimuat',
                  subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
                  onRetry: () => ref.invalidate(storesProvider),
                ),
              _ => const Padding(padding: EdgeInsets.all(24), child: Center(child: IkProgress())),
            },
            const SizedBox(height: 8),
            Text(
              'Toko simulasi dipakai untuk demo. Untuk data toko asli, unggah laporan dari Seller Centre.',
              style: TextStyle(fontSize: 14, color: context.ikatera.textSecondary),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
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
    final c = context.ikatera;
    final (modeText, canAct) = switch (store.mode) {
      StoreMode.simulated => ('Ikatera bisa menjalankan aksi (setelah kamu setujui).', true),
      StoreMode.imported => ('Hanya data laporan. Perubahan stok/harga kamu lakukan sendiri.', false),
      StoreMode.live => ('Koneksi API resmi belum aktif.', false),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(store.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.textPrimary)),
              ),
              MarketplaceChip(marketplace: store.marketplace),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 6, children: [
            if (store.mode == StoreMode.imported && store.lastImportedAt != null)
              ImportedDataBadge(uploadedAt: store.lastImportedAt!)
            else if (store.mode == StoreMode.simulated)
              const SimulationBadge(),
          ]),
          const SizedBox(height: 6),
          Text('${store.productCount} produk · ${store.orderCount} pesanan', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(canAct ? FLucideIcons.circleCheckBig : FLucideIcons.info, size: 16, color: canAct ? c.riskLow : c.textSecondary),
              const SizedBox(width: 6),
              Expanded(child: Text(modeText, style: TextStyle(fontSize: 14, color: c.textSecondary))),
            ],
          ),
        ],
      ),
    );
  }
}
