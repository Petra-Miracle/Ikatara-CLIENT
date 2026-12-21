import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../app/theme_mode.dart';
import '../../../core/network/health.dart';
import '../../auth/application/session_controller.dart';
import '../../../core/widgets/ik_ui.dart';
import '../../../app/routes.dart';
import '../../chat/presentation/widgets/app_drawer.dart';

/// Pengaturan: tema, status server, dan akun.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final health = ref.watch(serverHealthProvider);
    return Scaffold(
      drawer: const AppDrawer(current: AppRoutes.settings),
      appBar: AppBar(leading: const IkMenuButton(), title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Tampilan', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          // Pilihan tema = FRadio Forui, satu baris per pilihan (target sentuh ≥48dp).
          for (final (value, label) in const [
            (ThemeMode.system, 'Ikuti HP'),
            (ThemeMode.light, 'Terang'),
            (ThemeMode.dark, 'Gelap'),
          ])
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: IkButton.minHeight),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  inMutuallyExclusiveGroup: true,
                  child: FRadio(
                    value: mode == value,
                    label: Text(label),
                    onChange: (_) => ref.read(themeModeProvider.notifier).set(value),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),
          Text('Server', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          FTile(
            prefix: const Icon(FLucideIcons.server),
            title: Text(switch (health) {
              AsyncData(value: true) => 'Tersambung',
              AsyncData() || AsyncError() => 'Tidak tersambung',
              _ => 'Memeriksa...',
            }),
            suffix: IconButton(
              tooltip: 'Periksa ulang',
              icon: const Icon(FLucideIcons.refreshCw),
              onPressed: () => ref.invalidate(serverHealthProvider),
            ),
          ),
          const SizedBox(height: 24),
          Text('Akun', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          FTile(
            prefix: const Icon(FLucideIcons.circleUser),
            title: Text(ref.watch(currentUserProvider)?.name ?? '-'),
            subtitle: Text(ref.watch(currentUserProvider)?.email ?? ''),
          ),
          const SizedBox(height: 12),
          IkButton(
            variant: IkButtonVariant.outline,
            onPressed: () => ref.read(sessionProvider.notifier).logout(),
            icon: FLucideIcons.logOut,
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}
