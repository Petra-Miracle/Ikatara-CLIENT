import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:forui/assets.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/data_badges.dart';
import '../../../core/widgets/agent_avatar.dart';
import '../../auth/application/session_controller.dart';
import '../data/account_repository.dart';
import '../../../core/widgets/ik_ui.dart';
import 'widgets/store_name_row.dart';

/// "Hubungkan toko" untuk akun baru: menunjukkan 3 toko simulasi yang sudah
/// dibuatkan + pilihan unggah laporan toko asli. Jujur soal mode simulasi.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatara;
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
            padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.xl, AppSpacing.l, AppSpacing.xl),
            children: [
              const Align(alignment: Alignment.centerLeft, child: AgentAvatar(size: 48)),
              const SizedBox(height: AppSpacing.m),
              Text(
                'Halo, ${user?.name ?? 'Penjual'}!',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Toko terhubung:',
                style: TextStyle(fontSize: 15, color: c.textSecondary),
              ),
              const SizedBox(height: AppSpacing.m),
              for (final s in stores)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: IkCard(padding: const EdgeInsets.all(AppSpacing.s), child: StoreNameRow(store: s)),
                ),
              const SizedBox(height: AppSpacing.xxs),
              const Align(alignment: Alignment.centerLeft, child: SimulationBadge()),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Toko simulasi masih kosong. Unggah laporan untuk data asli.',
                style: TextStyle(fontSize: 15, color: c.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: IkButton(
                  onPressed: () => finish(),
                  icon: FLucideIcons.messageCircle,
                  child: const Text('Mulai ngobrol'),
                ),
              ),
              const SizedBox(height: AppSpacing.s),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: IkButton(variant: IkButtonVariant.outline,
                  onPressed: () => finish(AppRoutes.imports),
                  icon: FLucideIcons.fileSpreadsheet,
                  child: const Text('Unggah laporan penjualan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
