import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/data_badges.dart';
import '../../../core/widgets/marketplace_chip.dart';
import '../../auth/application/session_controller.dart';
import '../data/account_repository.dart';

/// "Hubungkan toko" untuk akun baru: menunjukkan 3 toko simulasi yang sudah
/// dibuatkan + pilihan unggah laporan toko asli. Jujur soal mode simulasi.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatera;
    final user = ref.watch(currentUserProvider);
    final stores = ref.watch(storesProvider).value?.stores ?? const [];
    void finish([String? next]) {
      ref.read(sessionProvider.notifier).finishOnboarding();
      if (next != null) context.push(next);
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Text(
                'Halo, ${user?.name ?? 'Penjual'}!',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Akunmu sudah siap. Ini toko yang terhubung ke Ikatera:',
                style: TextStyle(fontSize: 15, color: c.textSecondary),
              ),
              const SizedBox(height: 16),
              for (final s in stores)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppRadius.m),
                    border: Border.all(color: c.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(s.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.textPrimary)),
                      ),
                      MarketplaceChip(marketplace: s.marketplace),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              const Align(alignment: Alignment.centerLeft, child: SimulationBadge()),
              const SizedBox(height: 8),
              Text(
                'Toko ini memakai mode simulasi: belum terhubung ke akun marketplace asli dan masih kosong. '
                'Supaya Ikatera bisa menghitung omzet tokomu yang sebenarnya, unggah laporan pesanan dari Seller Centre.',
                style: TextStyle(fontSize: 15, color: c.textPrimary),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: () => finish(),
                  icon: const Icon(LucideIcons.messageCircle, size: 20),
                  label: const Text('Mulai ngobrol dengan Ikatera'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => finish(AppRoutes.imports),
                  icon: const Icon(LucideIcons.fileSpreadsheet, size: 20),
                  label: const Text('Unggah laporan penjualan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
