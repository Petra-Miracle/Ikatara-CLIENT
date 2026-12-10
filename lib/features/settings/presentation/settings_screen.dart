import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme_mode.dart';
import '../../../core/network/health.dart';
import '../../auth/application/session_controller.dart';

/// Pengaturan: tema, status server, dan akun.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final health = ref.watch(serverHealthProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Tampilan', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Ikuti HP')),
              ButtonSegment(value: ThemeMode.light, label: Text('Terang'), icon: Icon(LucideIcons.sun)),
              ButtonSegment(value: ThemeMode.dark, label: Text('Gelap'), icon: Icon(LucideIcons.moon)),
            ],
            selected: {mode},
            onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
          ),
          const SizedBox(height: 24),
          Text('Server', style: Theme.of(context).textTheme.titleSmall),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.server),
            title: Text(switch (health) {
              AsyncData(value: true) => 'Tersambung',
              AsyncData() || AsyncError() => 'Tidak tersambung',
              _ => 'Memeriksa...',
            }),
            trailing: IconButton(
              tooltip: 'Periksa ulang',
              icon: const Icon(LucideIcons.refreshCw),
              onPressed: () => ref.invalidate(serverHealthProvider),
            ),
          ),
          const SizedBox(height: 24),
          Text('Akun', style: Theme.of(context).textTheme.titleSmall),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.circleUser),
            title: Text(ref.watch(currentUserProvider)?.name ?? '-'),
            subtitle: Text(ref.watch(currentUserProvider)?.email ?? ''),
          ),
          OutlinedButton.icon(
            onPressed: () => ref.read(sessionProvider.notifier).logout(),
            icon: const Icon(LucideIcons.logOut),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}
