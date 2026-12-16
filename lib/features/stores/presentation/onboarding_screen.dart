import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:forui/assets.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/data_badges.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../auth/application/session_controller.dart';
import '../data/account_repository.dart';
import '../../../core/widgets/ik_ui.dart';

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
              const SizedBox(height: 4),
              Text('Tokomu sudah siap.', style: TextStyle(fontSize: 16, color: c.textSecondary)),
              const SizedBox(height: 24),
              if (stores.isNotEmpty)
                IkGroup(
                  children: [
                    for (final s in stores)
                      IkRow(
                        leading: IkIconDot(icon: FLucideIcons.store, color: s.marketplace.dotColor(c)),
                        title: s.name,
                        subtitle: Text(s.marketplace.label),
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              const Align(alignment: Alignment.centerLeft, child: SimulationBadge()),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: IkButton(
                  onPressed: () => finish(),
                  icon: FLucideIcons.messageCircle,
                  child: const Text('Mulai ngobrol'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: IkButton(variant: IkButtonVariant.outline,
                  onPressed: () => finish(AppRoutes.imports),
                  icon: FLucideIcons.fileSpreadsheet,
                  child: const Text('Pakai data toko asli'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
